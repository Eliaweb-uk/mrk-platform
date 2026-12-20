// Copyright (c) Eliaweb.co.uk and Mrkiani.com. Licensed under the MIT licence.
namespace Mrk.Security.Membership
{
    using System;
    using System.Globalization;
    using System.Security.Cryptography;
    using System.Text;

    /// <summary>
    /// Argon2id password hashes in the PHC string format
    /// <c>$argon2id$v=19$m=19456,t=2,p=1$salt$hash</c> (standard Base64 without padding).
    /// Defaults follow the OWASP Password Storage Cheat Sheet: m=19 MiB, t=2, p=1.
    /// </summary>
    public sealed class PasswordHasher
    {
        /// <summary>Prefix of every hash this class produces.</summary>
        public const string Prefix = "$argon2id$";

        private const int MaxMemoryKiB = 1024 * 1024; // 1 GiB
        private const int MaxIterations = 16;
        private const int MaxParallelism = 16;

        /// <summary>Initializes a new instance of the <see cref="PasswordHasher"/> class.</summary>
        public PasswordHasher(int memoryKiB = 19456, int iterations = 2, int parallelism = 1, int saltLength = 16, int hashLength = 32)
        {
            if (memoryKiB < 8 * parallelism || memoryKiB > MaxMemoryKiB || iterations < 1 || iterations > MaxIterations ||
                parallelism < 1 || parallelism > MaxParallelism || saltLength < 16 || saltLength > 64 || hashLength < 16 || hashLength > 64)
            {
                throw new ArgumentOutOfRangeException(nameof(memoryKiB), "Invalid Argon2id parameters.");
            }

            this.MemoryKiB = memoryKiB;
            this.Iterations = iterations;
            this.Parallelism = parallelism;
            this.SaltLength = saltLength;
            this.HashLength = hashLength;
        }

        /// <summary>Gets the memory cost in KiB.</summary>
        public int MemoryKiB { get; }

        /// <summary>Gets the number of passes.</summary>
        public int Iterations { get; }

        /// <summary>Gets the number of lanes.</summary>
        public int Parallelism { get; }

        /// <summary>Gets the salt length in bytes.</summary>
        public int SaltLength { get; }

        /// <summary>Gets the tag length in bytes.</summary>
        public int HashLength { get; }

        /// <summary>Returns true when <paramref name="stored"/> is an Argon2id PHC string.</summary>
        public static bool IsArgon2Hash(string stored) =>
            stored != null && stored.StartsWith(Prefix, StringComparison.Ordinal);

        /// <summary>Hashes a password with a new random salt.</summary>
        public string Hash(string password)
        {
            if (password == null)
            {
                throw new ArgumentNullException(nameof(password));
            }

            var salt = new byte[this.SaltLength];
            using (var rng = RandomNumberGenerator.Create())
            {
                rng.GetBytes(salt);
            }

            byte[] pwd = Encoding.UTF8.GetBytes(password);
            try
            {
                byte[] tag = Argon2id.Hash(pwd, salt, this.MemoryKiB, this.Iterations, this.Parallelism, this.HashLength);
                return string.Format(
                    CultureInfo.InvariantCulture,
                    "$argon2id$v=19$m={0},t={1},p={2}${3}${4}",
                    this.MemoryKiB,
                    this.Iterations,
                    this.Parallelism,
                    ToB64(salt),
                    ToB64(tag));
            }
            finally
            {
                Array.Clear(pwd, 0, pwd.Length);
            }
        }

        /// <summary>Verifies a password against a stored Argon2id PHC string. Malformed strings return false.</summary>
        public bool Verify(string password, string stored)
        {
            if (password == null || !TryParse(stored, out int m, out int t, out int p, out byte[] salt, out byte[] expected))
            {
                return false;
            }

            byte[] pwd = Encoding.UTF8.GetBytes(password);
            try
            {
                byte[] actual = Argon2id.Hash(pwd, salt, m, t, p, expected.Length);
                return FixedTimeEquals(actual, expected);
            }
            finally
            {
                Array.Clear(pwd, 0, pwd.Length);
            }
        }

        /// <summary>Returns true when a stored hash is not Argon2id or uses weaker parameters than this instance.</summary>
        public bool NeedsRehash(string stored)
        {
            if (!TryParse(stored, out int m, out int t, out int p, out byte[] salt, out byte[] hash))
            {
                return true;
            }

            return m < this.MemoryKiB || t < this.Iterations || p != this.Parallelism || hash.Length < this.HashLength || salt.Length < this.SaltLength;
        }

        internal static bool TryParse(string stored, out int m, out int t, out int p, out byte[] salt, out byte[] hash)
        {
            m = t = p = 0;
            salt = hash = null;
            if (!IsArgon2Hash(stored))
            {
                return false;
            }

            // "", "argon2id", "v=19", "m=..,t=..,p=..", salt, hash
            string[] parts = stored.Split('$');
            if (parts.Length != 6 || parts[2] != "v=19")
            {
                return false;
            }

            foreach (string kv in parts[3].Split(','))
            {
                int eq = kv.IndexOf('=');
                if (eq < 1 || !int.TryParse(kv.Substring(eq + 1), NumberStyles.None, CultureInfo.InvariantCulture, out int value))
                {
                    return false;
                }

                switch (kv.Substring(0, eq))
                {
                    case "m": m = value; break;
                    case "t": t = value; break;
                    case "p": p = value; break;
                    default: return false;
                }
            }

            if (p < 1 || p > MaxParallelism || t < 1 || t > MaxIterations || m < 8 * p || m > MaxMemoryKiB)
            {
                return false;
            }

            salt = FromB64(parts[4]);
            hash = FromB64(parts[5]);
            return salt != null && salt.Length >= 8 && hash != null && hash.Length >= 4 && hash.Length <= 64;
        }

        private static string ToB64(byte[] data) => Convert.ToBase64String(data).TrimEnd('=');

        private static byte[] FromB64(string s)
        {
            if (string.IsNullOrEmpty(s) || s.IndexOf('=') >= 0)
            {
                return null;
            }

            try
            {
                return Convert.FromBase64String(s.PadRight(s.Length + ((4 - (s.Length % 4)) % 4), '='));
            }
            catch (FormatException)
            {
                return null;
            }
        }

        private static bool FixedTimeEquals(byte[] a, byte[] b)
        {
            if (a.Length != b.Length)
            {
                return false;
            }

            int diff = 0;
            for (int i = 0; i < a.Length; i++)
            {
                diff |= a[i] ^ b[i];
            }

            return diff == 0;
        }
    }
}
