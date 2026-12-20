// Copyright (c) Eliaweb.co.uk and Mrkiani.com. Licensed under the MIT licence.
namespace Mrk.Security.Membership
{
    using System;
    using System.Collections.Specialized;
    using System.Configuration;
    using System.Configuration.Provider;
    using System.Data;
    using System.Data.SqlClient;
    using System.Globalization;
    using System.Reflection;
    using System.Text.RegularExpressions;
    using System.Web.Security;

    /// <summary>
    /// Drop-in replacement for <see cref="SqlMembershipProvider"/> that stores passwords as Argon2id
    /// (OWASP: m=19 MiB, t=2, p=1). Existing SHA-1/SHA-256 hashes keep working and are upgraded to
    /// Argon2id on the next successful sign-in, password change or reset. Uses the same aspnet_*
    /// tables and stored procedures, so DNN and every module keep using the normal membership APIs.
    /// </summary>
    /// <remarks>
    /// web.config attributes (all optional, removed before the base provider reads the config):
    /// argon2Enabled (default true; false = stop writing new Argon2 hashes, existing ones still verify),
    /// argon2MemoryKiB (19456), argon2Iterations (2), argon2Parallelism (1).
    /// Going back to the plain SqlMembershipProvider makes Argon2 users unable to sign in until they reset
    /// their password, so keep this provider installed once hashes are upgraded.
    /// </remarks>
    public class Argon2SqlMembershipProvider : SqlMembershipProvider
    {
        private const int HashedFormat = (int)MembershipPasswordFormat.Hashed;
        private const int CommandTimeout = 30;

        private static readonly MethodInfo EncodePasswordMethod = typeof(SqlMembershipProvider).GetMethod(
            "EncodePassword",
            BindingFlags.Instance | BindingFlags.NonPublic,
            null,
            new[] { typeof(string), typeof(int), typeof(string) },
            null);

        /// <summary>NIST SP 800-63B / NCSC minimum length; a site that already asks for more keeps its value.</summary>
        private const int MinimumPasswordLengthFloor = 8;

        [ThreadStatic]
        private static bool skipBreachCheck;

        private string connectionString;
        private bool writeArgon2 = true;
        private PasswordHasher hasher = new PasswordHasher();

        /// <summary>Gets a value indicating whether new hashes are written as Argon2id.</summary>
        public bool Argon2Active => this.writeArgon2 && this.PasswordFormat == MembershipPasswordFormat.Hashed;

        /// <inheritdoc/>
        public override void Initialize(string name, NameValueCollection config)
        {
            if (config == null)
            {
                throw new ArgumentNullException(nameof(config));
            }

            this.writeArgon2 = !string.Equals(Take(config, "argon2Enabled"), "false", StringComparison.OrdinalIgnoreCase);
            int m = ParseInt(Take(config, "argon2MemoryKiB"), 19456);
            int t = ParseInt(Take(config, "argon2Iterations"), 2);
            int p = ParseInt(Take(config, "argon2Parallelism"), 1);
            this.hasher = new PasswordHasher(m, t, p);
            BreachedPasswordChecker.ConfigEnabled = !string.Equals(Take(config, "breachedPasswordCheck"), "false", StringComparison.OrdinalIgnoreCase);

            // Minimum length 8 (keep a higher site value). No composition rules are added; up to 128 chars, spaces allowed.
            if (ParseInt(config["minRequiredPasswordLength"], 7) < MinimumPasswordLengthFloor)
            {
                config["minRequiredPasswordLength"] = MinimumPasswordLengthFloor.ToString(CultureInfo.InvariantCulture);
            }

            string csName = config["connectionStringName"];
            base.Initialize(name, config);

            var cs = string.IsNullOrEmpty(csName) ? null : ConfigurationManager.ConnectionStrings[csName];
            if (cs == null || string.IsNullOrWhiteSpace(cs.ConnectionString))
            {
                throw new ProviderException("Argon2SqlMembershipProvider: connection string '" + csName + "' was not found.");
            }

            this.connectionString = cs.ConnectionString;
        }

        /// <inheritdoc/>
        public override bool ValidateUser(string username, string password)
        {
            if (!CleanUserName(ref username) || !ValidPassword(password))
            {
                return false;
            }

            StoredPassword stored = this.GetStoredPassword(username);
            if (stored == null)
            {
                return false;
            }

            if (!PasswordHasher.IsArgon2Hash(stored.Password))
            {
                bool ok = base.ValidateUser(username, password);
                if (ok)
                {
                    this.UpgradeHash(username, password);
                }

                return ok;
            }

            if (!stored.IsApproved)
            {
                return false;
            }

            bool valid = this.hasher.Verify(password, stored.Password);
            this.UpdateUserInfo(username, valid, true, stored);
            if (valid && this.hasher.NeedsRehash(stored.Password))
            {
                this.UpgradeHash(username, password);
            }

            return valid;
        }

        /// <inheritdoc/>
        public override bool ChangePassword(string username, string oldPassword, string newPassword)
        {
            if (!CleanUserName(ref username) || !ValidPassword(oldPassword))
            {
                return false;
            }

            StoredPassword stored = this.GetStoredPassword(username);
            if (stored == null || !PasswordHasher.IsArgon2Hash(stored.Password))
            {
                bool changed = base.ChangePassword(username, oldPassword, newPassword);
                if (changed)
                {
                    this.UpgradeHash(username, newPassword);
                }

                return changed;
            }

            this.CheckNewPassword(username, newPassword);
            if (!this.CheckArgon2(username, oldPassword, stored))
            {
                return false;
            }

            this.SetPassword(username, newPassword, stored.Salt);
            return true;
        }

        /// <inheritdoc/>
        public override string ResetPassword(string username, string answer)
        {
            // The base class generates a random password and validates it; no need to look that one up.
            string newPassword;
            skipBreachCheck = true;
            try
            {
                newPassword = base.ResetPassword(username, answer);
            }
            finally
            {
                skipBreachCheck = false;
            }

            if (!string.IsNullOrEmpty(newPassword))
            {
                string name = username;
                if (CleanUserName(ref name))
                {
                    this.UpgradeHash(name, newPassword);
                }
            }

            return newPassword;
        }

        /// <inheritdoc/>
        public override MembershipUser CreateUser(string username, string password, string email, string passwordQuestion, string passwordAnswer, bool isApproved, object providerUserKey, out MembershipCreateStatus status)
        {
            MembershipUser user = base.CreateUser(username, password, email, passwordQuestion, passwordAnswer, isApproved, providerUserKey, out status);
            if (status == MembershipCreateStatus.Success && user != null)
            {
                this.UpgradeHash(user.UserName, password);
            }

            return user;
        }

        /// <summary>
        /// Adds the breached-password check (Have I Been Pwned, k-anonymity, fail-open) to the normal
        /// validation. Runs for new users and password changes, so every caller (DNN, Store, APIs) is covered.
        /// </summary>
        /// <param name="e">The validation arguments.</param>
        protected override void OnValidatingPassword(ValidatePasswordEventArgs e)
        {
            base.OnValidatingPassword(e);
            if (e == null || e.Cancel || skipBreachCheck)
            {
                return;
            }

            if (BreachedPasswordChecker.IsBreached(e.Password))
            {
                e.Cancel = true;
                e.FailureInformation = new MembershipPasswordException(BreachedPasswordChecker.DefaultMessage);
            }
        }

        /// <inheritdoc/>
        public override bool ChangePasswordQuestionAndAnswer(string username, string password, string newPasswordQuestion, string newPasswordAnswer)
        {
            if (!CleanUserName(ref username) || !ValidPassword(password))
            {
                return false;
            }

            StoredPassword stored = this.GetStoredPassword(username);
            if (stored == null || !PasswordHasher.IsArgon2Hash(stored.Password))
            {
                return base.ChangePasswordQuestionAndAnswer(username, password, newPasswordQuestion, newPasswordAnswer);
            }

            if (this.RequiresQuestionAndAnswer && (string.IsNullOrWhiteSpace(newPasswordQuestion) || string.IsNullOrWhiteSpace(newPasswordAnswer)))
            {
                throw new ArgumentException("The password question and answer are required.");
            }

            if (!this.CheckArgon2(username, password, stored))
            {
                return false;
            }

            string encodedAnswer = null;
            if (!string.IsNullOrWhiteSpace(newPasswordAnswer))
            {
                if (EncodePasswordMethod == null)
                {
                    throw new ProviderException("Argon2SqlMembershipProvider: cannot encode the password answer on this .NET version.");
                }

                encodedAnswer = (string)EncodePasswordMethod.Invoke(this, new object[] { newPasswordAnswer.Trim().ToLower(CultureInfo.InvariantCulture), stored.Format, stored.Salt });
            }

            using (var cmd = this.Procedure("dbo.aspnet_Membership_ChangePasswordQuestionAndAnswer"))
            using (cmd.Connection)
            {
                cmd.Parameters.Add(Param("@ApplicationName", this.ApplicationName));
                cmd.Parameters.Add(Param("@UserName", username));
                cmd.Parameters.Add(Param("@NewPasswordQuestion", string.IsNullOrWhiteSpace(newPasswordQuestion) ? (object)DBNull.Value : newPasswordQuestion.Trim()));
                cmd.Parameters.Add(Param("@NewPasswordAnswer", (object)encodedAnswer ?? DBNull.Value));
                return this.ExecuteReturn(cmd) == 0;
            }
        }

        /// <summary>Hashes a password with the configured Argon2id parameters (for tools and tests).</summary>
        public string HashPassword(string password) => this.hasher.Hash(password);

        private static string Take(NameValueCollection config, string key)
        {
            string value = config[key];
            config.Remove(key);
            return value;
        }

        private static int ParseInt(string value, int fallback) =>
            int.TryParse(value, NumberStyles.Integer, CultureInfo.InvariantCulture, out int n) ? n : fallback;

        private static bool CleanUserName(ref string username)
        {
            if (username == null)
            {
                return false;
            }

            username = username.Trim();
            return username.Length > 0 && username.Length <= 256 && username.IndexOf(',') < 0;
        }

        private static bool ValidPassword(string password) => !string.IsNullOrEmpty(password) && password.Length <= 128;

        private static SqlParameter Param(string name, object value) => new SqlParameter(name, value ?? DBNull.Value);

        private void CheckNewPassword(string username, string newPassword)
        {
            if (string.IsNullOrEmpty(newPassword) || newPassword.Length > 128)
            {
                throw new ArgumentException("The new password is empty or too long.", nameof(newPassword));
            }

            if (newPassword.Length < this.MinRequiredPasswordLength)
            {
                throw new ArgumentException("The new password is shorter than " + this.MinRequiredPasswordLength.ToString(CultureInfo.InvariantCulture) + " characters.", nameof(newPassword));
            }

            int nonAlnum = 0;
            foreach (char c in newPassword)
            {
                if (!char.IsLetterOrDigit(c))
                {
                    nonAlnum++;
                }
            }

            if (nonAlnum < this.MinRequiredNonAlphanumericCharacters)
            {
                throw new ArgumentException("The new password needs more non-alphanumeric characters.", nameof(newPassword));
            }

            if (!string.IsNullOrEmpty(this.PasswordStrengthRegularExpression) &&
                !Regex.IsMatch(newPassword, this.PasswordStrengthRegularExpression))
            {
                throw new ArgumentException("The new password does not match the required pattern.", nameof(newPassword));
            }

            var args = new ValidatePasswordEventArgs(username, newPassword, false);
            this.OnValidatingPassword(args);
            if (args.Cancel)
            {
                if (args.FailureInformation != null)
                {
                    throw args.FailureInformation;
                }

                throw new ArgumentException("The custom password validation failed.", nameof(newPassword));
            }
        }

        private bool CheckArgon2(string username, string password, StoredPassword stored)
        {
            if (!stored.IsApproved)
            {
                return false;
            }

            bool valid = this.hasher.Verify(password, stored.Password);
            this.UpdateUserInfo(username, valid, false, stored);
            return valid;
        }

        /// <summary>Replaces a correct password's hash with Argon2id without touching LastPasswordChangedDate or the salt.</summary>
        private void UpgradeHash(string username, string password)
        {
            if (!this.Argon2Active || !ValidPassword(password))
            {
                return;
            }

            string hash = this.hasher.Hash(password);
            using (var conn = new SqlConnection(this.connectionString))
            using (var cmd = new SqlCommand(
                @"UPDATE m SET m.Password = @Password, m.PasswordFormat = @Format
                  FROM dbo.aspnet_Membership m
                  INNER JOIN dbo.aspnet_Users u ON u.UserId = m.UserId
                  INNER JOIN dbo.aspnet_Applications a ON a.ApplicationId = u.ApplicationId
                  WHERE a.LoweredApplicationName = LOWER(@ApplicationName) AND u.LoweredUserName = LOWER(@UserName)",
                conn))
            {
                cmd.CommandTimeout = CommandTimeout;
                cmd.Parameters.Add(new SqlParameter("@Password", SqlDbType.NVarChar, 128) { Value = hash });
                cmd.Parameters.Add(new SqlParameter("@Format", SqlDbType.Int) { Value = HashedFormat });
                cmd.Parameters.Add(Param("@ApplicationName", this.ApplicationName));
                cmd.Parameters.Add(Param("@UserName", username));
                conn.Open();
                cmd.ExecuteNonQuery();
            }
        }

        /// <summary>Sets a new password (Argon2id) through the standard procedure, which also updates LastPasswordChangedDate.</summary>
        private void SetPassword(string username, string newPassword, string salt)
        {
            string hash = this.hasher.Hash(newPassword);
            using (var cmd = this.Procedure("dbo.aspnet_Membership_SetPassword"))
            using (cmd.Connection)
            {
                cmd.Parameters.Add(Param("@ApplicationName", this.ApplicationName));
                cmd.Parameters.Add(Param("@UserName", username));
                cmd.Parameters.Add(new SqlParameter("@NewPassword", SqlDbType.NVarChar, 128) { Value = hash });
                cmd.Parameters.Add(new SqlParameter("@PasswordSalt", SqlDbType.NVarChar, 128) { Value = salt ?? string.Empty });
                cmd.Parameters.Add(new SqlParameter("@CurrentTimeUtc", SqlDbType.DateTime) { Value = DateTime.UtcNow });
                cmd.Parameters.Add(new SqlParameter("@PasswordFormat", SqlDbType.Int) { Value = HashedFormat });
                if (this.ExecuteReturn(cmd) != 0)
                {
                    throw new ProviderException("Argon2SqlMembershipProvider: the password could not be saved.");
                }
            }
        }

        private void UpdateUserInfo(string username, bool isPasswordCorrect, bool updateLastLogin, StoredPassword stored)
        {
            DateTime now = DateTime.UtcNow;
            using (var cmd = this.Procedure("dbo.aspnet_Membership_UpdateUserInfo"))
            using (cmd.Connection)
            {
                cmd.Parameters.Add(Param("@ApplicationName", this.ApplicationName));
                cmd.Parameters.Add(Param("@UserName", username));
                cmd.Parameters.Add(new SqlParameter("@IsPasswordCorrect", SqlDbType.Bit) { Value = isPasswordCorrect });
                cmd.Parameters.Add(new SqlParameter("@UpdateLastLoginActivityDate", SqlDbType.Bit) { Value = updateLastLogin });
                cmd.Parameters.Add(new SqlParameter("@MaxInvalidPasswordAttempts", SqlDbType.Int) { Value = this.MaxInvalidPasswordAttempts });
                cmd.Parameters.Add(new SqlParameter("@PasswordAttemptWindow", SqlDbType.Int) { Value = this.PasswordAttemptWindow });
                cmd.Parameters.Add(new SqlParameter("@CurrentTimeUtc", SqlDbType.DateTime) { Value = now });
                cmd.Parameters.Add(new SqlParameter("@LastLoginDate", SqlDbType.DateTime) { Value = isPasswordCorrect ? now : stored.LastLoginDate });
                cmd.Parameters.Add(new SqlParameter("@LastActivityDate", SqlDbType.DateTime) { Value = isPasswordCorrect ? now : stored.LastActivityDate });
                this.ExecuteReturn(cmd);
            }
        }

        /// <summary>Reads the stored password; null when the user does not exist or is locked out.</summary>
        private StoredPassword GetStoredPassword(string username)
        {
            using (var cmd = this.Procedure("dbo.aspnet_Membership_GetPasswordWithFormat"))
            using (cmd.Connection)
            {
                cmd.Parameters.Add(Param("@ApplicationName", this.ApplicationName));
                cmd.Parameters.Add(Param("@UserName", username));
                cmd.Parameters.Add(new SqlParameter("@UpdateLastLoginActivityDate", SqlDbType.Bit) { Value = false });
                cmd.Parameters.Add(new SqlParameter("@CurrentTimeUtc", SqlDbType.DateTime) { Value = DateTime.UtcNow });
                var ret = new SqlParameter("@ReturnValue", SqlDbType.Int) { Direction = ParameterDirection.ReturnValue };
                cmd.Parameters.Add(ret);
                cmd.Connection.Open();
                StoredPassword result = null;
                using (var reader = cmd.ExecuteReader(CommandBehavior.SingleRow))
                {
                    if (reader.Read())
                    {
                        result = new StoredPassword
                        {
                            Password = reader.IsDBNull(0) ? null : reader.GetString(0),
                            Format = reader.GetInt32(1),
                            Salt = reader.IsDBNull(2) ? string.Empty : reader.GetString(2),
                            IsApproved = reader.GetBoolean(5),
                            LastLoginDate = reader.IsDBNull(6) ? DateTime.UtcNow : reader.GetDateTime(6),
                            LastActivityDate = reader.IsDBNull(7) ? DateTime.UtcNow : reader.GetDateTime(7),
                        };
                    }
                }

                int status = ret.Value is int s ? s : 0;
                return status == 0 ? result : null;
            }
        }

        private SqlCommand Procedure(string name)
        {
            return new SqlCommand(name, new SqlConnection(this.connectionString)) { CommandType = CommandType.StoredProcedure, CommandTimeout = CommandTimeout };
        }

        private int ExecuteReturn(SqlCommand cmd)
        {
            var ret = new SqlParameter("@ReturnValue", SqlDbType.Int) { Direction = ParameterDirection.ReturnValue };
            cmd.Parameters.Add(ret);
            if (cmd.Connection.State != ConnectionState.Open)
            {
                cmd.Connection.Open();
            }

            cmd.ExecuteNonQuery();
            return ret.Value is int s ? s : 0;
        }

        private sealed class StoredPassword
        {
            public string Password { get; set; }

            public int Format { get; set; }

            public string Salt { get; set; }

            public bool IsApproved { get; set; }

            public DateTime LastLoginDate { get; set; }

            public DateTime LastActivityDate { get; set; }
        }
    }
}
