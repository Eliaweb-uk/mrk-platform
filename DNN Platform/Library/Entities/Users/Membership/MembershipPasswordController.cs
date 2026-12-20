// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information

namespace DotNetNuke.Entities.Users.Membership
{
    using System;
    using System.Collections.Generic;
    using System.Diagnostics.CodeAnalysis;
    using System.Linq;
    using System.Security.Cryptography;
    using System.Text;

    using DotNetNuke.Common;
    using DotNetNuke.Common.Lists;
    using DotNetNuke.Common.Utilities;
    using DotNetNuke.Data;
    using DotNetNuke.Entities.Portals;
    using DotNetNuke.Instrumentation;

    using Microsoft.Extensions.DependencyInjection;

    using Mrk.Security.Membership;

    public class MembershipPasswordController(ListController listController, DataProvider dataProvider)
    {
        private static readonly ILog Logger = LoggerSource.Instance.GetLogger(typeof(MembershipPasswordController));
        private readonly ListController listController = listController ?? Globals.GetCurrentServiceProvider().GetRequiredService<ListController>();
        private readonly DataProvider dataProvider = dataProvider ?? DataProvider.Instance();

        /// <summary> Initializes a new instance of the <see cref="MembershipPasswordController"/> class.</summary>
        [Obsolete("Deprecated in DotNetNuke 10.2.4. Please use overload with ListController. Scheduled removal in v12.0.0.")]
        public MembershipPasswordController()
            : this(null, null)
        {
        }

        /// <summary>returns the password history of the supplied user.</summary>
        /// <param name="userId">The user ID.</param>
        /// <returns>list of PasswordHistory objects.</returns>
        public List<PasswordHistory> GetPasswordHistory(int userId)
        {
            return this.GetPasswordHistory(userId, Null.NullInteger);
        }

        /// <summary>returns the password history of the supplied user.</summary>
        /// <param name="userId">The user ID.</param>
        /// <param name="portalId">portalid - futureproofing against any setting become site level.</param>
        /// <returns>list of PasswordHistory objects.</returns>
        public List<PasswordHistory> GetPasswordHistory(int userId, int portalId)
        {
            var settings = new MembershipPasswordSettings(portalId);
            List<PasswordHistory> history =
                CBO.FillCollection<PasswordHistory>(this.dataProvider.GetPasswordHistory(userId, settings.NumberOfPasswordsStored, settings.NumberOfDaysBeforePasswordReuse));
            return history;
        }

        /// <summary>checks to see if the password is in history and adds it if it is not.</summary>
        /// <param name="userId">The user ID.</param>
        /// <param name="portalId">portalid - futureproofing against any setting become site level.</param>
        /// <param name="newPassword">users new password suggestion.</param>
        /// <returns>true if password has not been used in users history, false otherwise.</returns>
        public bool IsPasswordInHistory(int userId, int portalId, string newPassword)
        {
            return this.IsPasswordInHistory(userId, portalId, newPassword, true);
        }

        /// <summary>checks to see if the password is in history and adds it if it is not.</summary>
        /// <param name="userId">The user ID.</param>
        /// <param name="portalId">portalid - futureproofing against any setting become site level.</param>
        /// <param name="newPassword">users new password suggestion.</param>
        /// <param name="autoAdd">If set true then add the password into history if its not used yet.</param>
        /// <returns>true if password has not been used in users history, false otherwise.</returns>
        public bool IsPasswordInHistory(int userId, int portalId, string newPassword, bool autoAdd)
        {
            Requires.NotNullOrEmpty("newPassword", newPassword);
            bool isPreviouslyUsed = false;
            var settings = new MembershipPasswordSettings(portalId);
            if (settings.EnablePasswordHistory)
            {
                if (!this.IsPasswordPreviouslyUsed(userId, newPassword))
                {
                    if (autoAdd)
                    {
                        this.AddPasswordHistory(userId, newPassword, settings.NumberOfPasswordsStored, settings.NumberOfDaysBeforePasswordReuse);
                    }
                }
                else
                {
                    isPreviouslyUsed = true;
                }
            }

            return isPreviouslyUsed;
        }

        /// <summary>checks if the new password matches a previously used password when hashed with the same salt.</summary>
        /// <param name="userId">The user ID.</param>
        /// <param name="password">users entered new password.</param>
        /// <returns>true if previously used, false otherwise.</returns>
        public bool IsPasswordPreviouslyUsed(int userId, string password)
        {
            bool foundMatch = false;

            // MRK Platform: new entries are Argon2id (PHC string). Older entries keep DNN's salted SHA-1
            // until they age out of the history, because the old passwords cannot be re-hashed.
            var argon2 = new PasswordHasher();
            List<PasswordHistory> history = this.GetPasswordHistory(userId);
            using (HashAlgorithm ha = HashAlgorithm.Create())
            {
                foreach (PasswordHistory ph in history)
                {
                    if (PasswordHasher.IsArgon2Hash(ph.Password))
                    {
                        if (argon2.Verify(password, ph.Password))
                        {
                            foundMatch = true;
                            break;
                        }

                        continue;
                    }

                    string oldEncodedPassword = ph.Password;
                    byte[] oldSalt = Convert.FromBase64String(ph.PasswordSalt);
                    byte[] bytePassword = Encoding.Unicode.GetBytes(password);
                    var inputBuffer = new byte[bytePassword.Length + 16];
                    Buffer.BlockCopy(bytePassword, 0, inputBuffer, 0, bytePassword.Length);
                    Buffer.BlockCopy(oldSalt, 0, inputBuffer, bytePassword.Length, 16);
                    byte[] bhashedPassword = ha.ComputeHash(inputBuffer);
                    string hashedPassword = Convert.ToBase64String(bhashedPassword);
                    if (hashedPassword == oldEncodedPassword)
                    {
                        foundMatch = true;
                        break;
                    }
                }
            }

            return foundMatch;
        }

        /// <summary>checks if the password reset token being used is valid i.e. has not been used before and is within the the expiration period.</summary>
        /// <param name="userId">user attempting to reset their password.</param>
        /// <param name="resetToken">reset token supplied via email link.</param>
        /// <returns>true if value matches (so has not been used before) and is within expiration window.</returns>
        [SuppressMessage("Microsoft.Performance", "CA1822:MarkMembersAsStatic", Justification = "Breaking change")]
        public bool IsValidToken(int userId, Guid resetToken)
        {
            if (UserController.Instance.GetCurrentUserInfo().PasswordResetToken == resetToken &&
                UserController.Instance.GetCurrentUserInfo().PasswordResetExpiration <= DateTime.Now)
            {
                return true;
            }

            return false;
        }

        /// <summary>
        /// Checks if user entered password is on the list of banned passwords
        /// combines host level list with current site level list.
        /// </summary>
        /// <param name="inputString">user entered password.</param>
        /// <returns>true if password found, false otherwise.</returns>
        [SuppressMessage("Microsoft.Performance", "CA1822:MarkMembersAsStatic", Justification = "Breaking change")]
        public bool FoundBannedPassword(string inputString)
        {
            const string ListName = "BannedPasswords";

            var settings = PortalController.Instance.GetCurrentSettings();

            IEnumerable<ListEntryInfo> listEntryHostInfos = this.listController.GetListEntryInfoItems(ListName, string.Empty, Null.NullInteger);
            IEnumerable<ListEntryInfo> listEntryPortalInfos =
                this.listController.GetListEntryInfoItems($"{ListName}-{settings.PortalId}", string.Empty, settings.PortalId);

            IEnumerable<ListEntryInfo> query2 = listEntryHostInfos.Where(test => test.Text == inputString);
            IEnumerable<ListEntryInfo> query3 = listEntryPortalInfos.Where(test => test.Text == inputString);

            if (query2.Any() || query3.Any())
            {
                return true;
            }

            return false;
        }

        /// <summary>
        /// MRK Platform: checks a new password against the Have I Been Pwned range API (k-anonymity: only the
        /// first 5 hex characters of its SHA-1 are sent). Fail-open: when the API is unreachable the password
        /// is allowed and a warning is logged. Off when host setting MrkBreachedPasswordCheck = False.
        /// </summary>
        /// <param name="password">The new password.</param>
        /// <returns>true when the password appeared in a known data breach.</returns>
        [SuppressMessage("Microsoft.Performance", "CA1822:MarkMembersAsStatic", Justification = "Instance API like the other checks")]
        public bool IsBreachedPassword(string password)
        {
            if (string.IsNullOrEmpty(password) || !BreachedPasswordChecker.IsActive)
            {
                return false;
            }

            bool? found = BreachedPasswordChecker.Check(password);
            if (found == null)
            {
                Logger.Warn("Breached-password check skipped (fail-open), Have I Been Pwned not reachable: " + BreachedPasswordChecker.LastError);
            }

            return found == true;
        }

        private void AddPasswordHistory(int userId, string password, int passwordsRetained, int daysRetained)
        {
            // MRK Platform: Argon2id (OWASP m=19 MiB, t=2, p=1). The salt is inside the PHC string;
            // the PasswordSalt column (NOT NULL) only records the scheme.
            string hashedPassword = new PasswordHasher().Hash(password);
            this.dataProvider.AddPasswordHistory(userId, hashedPassword, "argon2id", passwordsRetained, daysRetained);
        }
    }
}
