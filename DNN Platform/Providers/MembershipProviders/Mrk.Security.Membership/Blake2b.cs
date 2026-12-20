// Copyright (c) Eliaweb.co.uk and Mrkiani.com. Licensed under the MIT licence.
namespace Mrk.Security.Membership
{
    using System;

    /// <summary>BLAKE2b (RFC 7693) without a key, output length 1..64 bytes. Used by <see cref="Argon2id"/>.</summary>
    internal sealed class Blake2b
    {
        private static readonly ulong[] IV =
        {
            0x6A09E667F3BCC908UL, 0xBB67AE8584CAA73BUL, 0x3C6EF372FE94F82BUL, 0xA54FF53A5F1D36F1UL,
            0x510E527FADE682D1UL, 0x9B05688C2B3E6C1FUL, 0x1F83D9ABFB41BD6BUL, 0x5BE0CD19137E2179UL,
        };

        private static readonly byte[][] Sigma =
        {
            new byte[] { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 },
            new byte[] { 14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3 },
            new byte[] { 11, 8, 12, 0, 5, 2, 15, 13, 10, 14, 3, 6, 7, 1, 9, 4 },
            new byte[] { 7, 9, 3, 1, 13, 12, 11, 14, 2, 6, 5, 10, 4, 0, 15, 8 },
            new byte[] { 9, 0, 5, 7, 2, 4, 10, 15, 14, 1, 11, 12, 6, 8, 3, 13 },
            new byte[] { 2, 12, 6, 10, 0, 11, 8, 3, 4, 13, 7, 5, 15, 14, 1, 9 },
            new byte[] { 12, 5, 1, 15, 14, 13, 4, 10, 0, 7, 6, 3, 9, 2, 8, 11 },
            new byte[] { 13, 11, 7, 14, 12, 1, 3, 9, 5, 0, 15, 4, 8, 6, 2, 10 },
            new byte[] { 6, 15, 14, 9, 11, 3, 0, 8, 12, 2, 13, 7, 1, 4, 10, 5 },
            new byte[] { 10, 2, 8, 4, 7, 6, 1, 5, 15, 11, 9, 14, 3, 12, 13, 0 },
        };

        private readonly ulong[] h = new ulong[8];
        private readonly byte[] buffer = new byte[128];
        private readonly ulong[] m = new ulong[16];
        private readonly ulong[] v = new ulong[16];
        private readonly int outLength;
        private int bufferLength;
        private ulong t0;
        private ulong t1;

        public Blake2b(int outLength)
        {
            if (outLength < 1 || outLength > 64)
            {
                throw new ArgumentOutOfRangeException(nameof(outLength));
            }

            this.outLength = outLength;
            Array.Copy(IV, this.h, 8);
            this.h[0] ^= 0x01010000UL ^ (ulong)outLength;
        }

        public static byte[] Hash(int outLength, params byte[][] parts)
        {
            var b = new Blake2b(outLength);
            foreach (var p in parts)
            {
                b.Update(p, 0, p.Length);
            }

            return b.Final();
        }

        public void Update(byte[] data, int offset, int count)
        {
            while (count > 0)
            {
                if (this.bufferLength == 128)
                {
                    this.Increment(128);
                    this.Compress(this.buffer, 0, false);
                    this.bufferLength = 0;
                }

                int n = Math.Min(128 - this.bufferLength, count);
                Buffer.BlockCopy(data, offset, this.buffer, this.bufferLength, n);
                this.bufferLength += n;
                offset += n;
                count -= n;
            }
        }

        public byte[] Final()
        {
            this.Increment((ulong)this.bufferLength);
            Array.Clear(this.buffer, this.bufferLength, 128 - this.bufferLength);
            this.Compress(this.buffer, 0, true);
            var full = new byte[64];
            for (int i = 0; i < 8; i++)
            {
                LittleEndian.Write64(full, i * 8, this.h[i]);
            }

            var result = new byte[this.outLength];
            Buffer.BlockCopy(full, 0, result, 0, this.outLength);
            Array.Clear(full, 0, 64);
            return result;
        }

        private static ulong RotR(ulong x, int n) => (x >> n) | (x << (64 - n));

        private void Increment(ulong n)
        {
            this.t0 += n;
            if (this.t0 < n)
            {
                this.t1++;
            }
        }

        private void Compress(byte[] block, int offset, bool last)
        {
            var mm = this.m;
            var vv = this.v;
            for (int i = 0; i < 16; i++)
            {
                mm[i] = LittleEndian.Read64(block, offset + (i * 8));
            }

            for (int i = 0; i < 8; i++)
            {
                vv[i] = this.h[i];
                vv[i + 8] = IV[i];
            }

            vv[12] ^= this.t0;
            vv[13] ^= this.t1;
            if (last)
            {
                vv[14] = ~vv[14];
            }

            for (int r = 0; r < 12; r++)
            {
                var s = Sigma[r % 10];
                G(vv, 0, 4, 8, 12, mm[s[0]], mm[s[1]]);
                G(vv, 1, 5, 9, 13, mm[s[2]], mm[s[3]]);
                G(vv, 2, 6, 10, 14, mm[s[4]], mm[s[5]]);
                G(vv, 3, 7, 11, 15, mm[s[6]], mm[s[7]]);
                G(vv, 0, 5, 10, 15, mm[s[8]], mm[s[9]]);
                G(vv, 1, 6, 11, 12, mm[s[10]], mm[s[11]]);
                G(vv, 2, 7, 8, 13, mm[s[12]], mm[s[13]]);
                G(vv, 3, 4, 9, 14, mm[s[14]], mm[s[15]]);
            }

            for (int i = 0; i < 8; i++)
            {
                this.h[i] ^= vv[i] ^ vv[i + 8];
            }
        }

        private static void G(ulong[] v, int a, int b, int c, int d, ulong x, ulong y)
        {
            v[a] = v[a] + v[b] + x;
            v[d] = RotR(v[d] ^ v[a], 32);
            v[c] = v[c] + v[d];
            v[b] = RotR(v[b] ^ v[c], 24);
            v[a] = v[a] + v[b] + y;
            v[d] = RotR(v[d] ^ v[a], 16);
            v[c] = v[c] + v[d];
            v[b] = RotR(v[b] ^ v[c], 63);
        }
    }

    internal static class LittleEndian
    {
        public static ulong Read64(byte[] b, int o) =>
            b[o] | ((ulong)b[o + 1] << 8) | ((ulong)b[o + 2] << 16) | ((ulong)b[o + 3] << 24) |
            ((ulong)b[o + 4] << 32) | ((ulong)b[o + 5] << 40) | ((ulong)b[o + 6] << 48) | ((ulong)b[o + 7] << 56);

        public static void Write64(byte[] b, int o, ulong x)
        {
            for (int i = 0; i < 8; i++)
            {
                b[o + i] = (byte)(x >> (8 * i));
            }
        }

        public static byte[] U32(uint x) => new[] { (byte)x, (byte)(x >> 8), (byte)(x >> 16), (byte)(x >> 24) };
    }
}
