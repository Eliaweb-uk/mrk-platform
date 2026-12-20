// Copyright (c) Eliaweb.co.uk and Mrkiani.com. Licensed under the MIT licence.
namespace Mrk.Security.Membership
{
    using System;

    /// <summary>Argon2id (RFC 9106, version 0x13), pure managed code with no extra dependencies.</summary>
    public static class Argon2id
    {
        private const int BlockWords = 128; // 1024-byte block = 128 x 64-bit words
        private const int SyncPoints = 4;
        private const uint Version = 0x13;
        private const uint TypeId = 2;

        /// <summary>Computes a raw Argon2id tag.</summary>
        /// <param name="password">Password bytes.</param>
        /// <param name="salt">Salt (at least 8 bytes).</param>
        /// <param name="memoryKiB">Memory cost in KiB.</param>
        /// <param name="iterations">Number of passes.</param>
        /// <param name="parallelism">Number of lanes (computed sequentially).</param>
        /// <param name="tagLength">Output length in bytes (at least 4).</param>
        /// <param name="secret">Optional secret key K.</param>
        /// <param name="associatedData">Optional associated data X.</param>
        /// <returns>The tag.</returns>
        public static byte[] Hash(byte[] password, byte[] salt, int memoryKiB, int iterations, int parallelism, int tagLength, byte[] secret = null, byte[] associatedData = null)
        {
            if (password == null)
            {
                throw new ArgumentNullException(nameof(password));
            }

            if (salt == null || salt.Length < 8)
            {
                throw new ArgumentException("Salt must be at least 8 bytes.", nameof(salt));
            }

            if (parallelism < 1 || parallelism > 0xFFFFFF || iterations < 1 || tagLength < 4 || memoryKiB < 8 * parallelism)
            {
                throw new ArgumentOutOfRangeException(nameof(memoryKiB), "Invalid Argon2 parameters.");
            }

            secret = secret ?? new byte[0];
            associatedData = associatedData ?? new byte[0];

            // H0
            var h0Hasher = new Blake2b(64);
            void Add(byte[] d) => h0Hasher.Update(d, 0, d.Length);
            Add(LittleEndian.U32((uint)parallelism));
            Add(LittleEndian.U32((uint)tagLength));
            Add(LittleEndian.U32((uint)memoryKiB));
            Add(LittleEndian.U32((uint)iterations));
            Add(LittleEndian.U32(Version));
            Add(LittleEndian.U32(TypeId));
            Add(LittleEndian.U32((uint)password.Length));
            Add(password);
            Add(LittleEndian.U32((uint)salt.Length));
            Add(salt);
            Add(LittleEndian.U32((uint)secret.Length));
            Add(secret);
            Add(LittleEndian.U32((uint)associatedData.Length));
            Add(associatedData);
            byte[] h0 = h0Hasher.Final();

            int segmentLength = memoryKiB / (SyncPoints * parallelism);
            int laneLength = segmentLength * SyncPoints;
            int blockCount = laneLength * parallelism;
            var memory = new ulong[(long)blockCount * BlockWords];
            var blockBytes = new byte[1024];

            try
            {
                for (int lane = 0; lane < parallelism; lane++)
                {
                    for (uint j = 0; j < 2; j++)
                    {
                        var input = new byte[72];
                        Buffer.BlockCopy(h0, 0, input, 0, 64);
                        Buffer.BlockCopy(LittleEndian.U32(j), 0, input, 64, 4);
                        Buffer.BlockCopy(LittleEndian.U32((uint)lane), 0, input, 68, 4);
                        byte[] b = HPrime(1024, input);
                        int off = ((lane * laneLength) + (int)j) * BlockWords;
                        for (int w = 0; w < BlockWords; w++)
                        {
                            memory[off + w] = LittleEndian.Read64(b, w * 8);
                        }

                        Array.Clear(b, 0, b.Length);
                        Array.Clear(input, 0, input.Length);
                    }
                }

                var ctx = new Context(memory, parallelism, laneLength, segmentLength, blockCount, iterations);
                for (int pass = 0; pass < iterations; pass++)
                {
                    for (int slice = 0; slice < SyncPoints; slice++)
                    {
                        for (int lane = 0; lane < parallelism; lane++)
                        {
                            ctx.FillSegment(pass, lane, slice);
                        }
                    }
                }

                // Final block: XOR of the last block of every lane.
                var final = new ulong[BlockWords];
                for (int lane = 0; lane < parallelism; lane++)
                {
                    int off = ((lane * laneLength) + laneLength - 1) * BlockWords;
                    for (int w = 0; w < BlockWords; w++)
                    {
                        final[w] ^= memory[off + w];
                    }
                }

                for (int w = 0; w < BlockWords; w++)
                {
                    LittleEndian.Write64(blockBytes, w * 8, final[w]);
                }

                return HPrime(tagLength, blockBytes);
            }
            finally
            {
                Array.Clear(memory, 0, memory.Length);
                Array.Clear(blockBytes, 0, blockBytes.Length);
                Array.Clear(h0, 0, h0.Length);
            }
        }

        /// <summary>Variable-length hash H' from RFC 9106 section 3.3.</summary>
        internal static byte[] HPrime(int length, byte[] input)
        {
            byte[] len = LittleEndian.U32((uint)length);
            if (length <= 64)
            {
                return Blake2b.Hash(length, len, input);
            }

            var result = new byte[length];
            int r = ((length + 31) / 32) - 2;
            byte[] v = Blake2b.Hash(64, len, input);
            Buffer.BlockCopy(v, 0, result, 0, 32);
            int pos = 32;
            for (int i = 2; i <= r; i++)
            {
                v = Blake2b.Hash(64, v);
                Buffer.BlockCopy(v, 0, result, pos, 32);
                pos += 32;
            }

            byte[] last = Blake2b.Hash(length - (32 * r), v);
            Buffer.BlockCopy(last, 0, result, pos, last.Length);
            return result;
        }

        private sealed class Context
        {
            private readonly ulong[] memory;
            private readonly int lanes;
            private readonly int laneLength;
            private readonly int segmentLength;
            private readonly int blockCount;
            private readonly int passes;
            private readonly ulong[] r = new ulong[BlockWords];
            private readonly ulong[] tmp = new ulong[BlockWords];
            private readonly ulong[] zero = new ulong[BlockWords];
            private readonly ulong[] inputBlock = new ulong[BlockWords];
            private readonly ulong[] addressBlock = new ulong[BlockWords];

            public Context(ulong[] memory, int lanes, int laneLength, int segmentLength, int blockCount, int passes)
            {
                this.memory = memory;
                this.lanes = lanes;
                this.laneLength = laneLength;
                this.segmentLength = segmentLength;
                this.blockCount = blockCount;
                this.passes = passes;
            }

            public void FillSegment(int pass, int lane, int slice)
            {
                bool dataIndependent = pass == 0 && slice < SyncPoints / 2;
                if (dataIndependent)
                {
                    Array.Clear(this.inputBlock, 0, BlockWords);
                    this.inputBlock[0] = (ulong)pass;
                    this.inputBlock[1] = (ulong)lane;
                    this.inputBlock[2] = (ulong)slice;
                    this.inputBlock[3] = (ulong)this.blockCount;
                    this.inputBlock[4] = (ulong)this.passes;
                    this.inputBlock[5] = TypeId;
                }

                int startIndex = 0;
                if (pass == 0 && slice == 0)
                {
                    startIndex = 2;
                    if (dataIndependent)
                    {
                        this.NextAddresses();
                    }
                }

                int currOffset = (lane * this.laneLength) + (slice * this.segmentLength) + startIndex;
                int prevOffset = (currOffset % this.laneLength == 0) ? currOffset + this.laneLength - 1 : currOffset - 1;

                for (int i = startIndex; i < this.segmentLength; i++, currOffset++, prevOffset++)
                {
                    if (currOffset % this.laneLength == 1)
                    {
                        prevOffset = currOffset - 1;
                    }

                    ulong pseudoRand;
                    if (dataIndependent)
                    {
                        if (i % BlockWords == 0)
                        {
                            this.NextAddresses();
                        }

                        pseudoRand = this.addressBlock[i % BlockWords];
                    }
                    else
                    {
                        pseudoRand = this.memory[prevOffset * BlockWords];
                    }

                    int refLane = (int)((pseudoRand >> 32) % (ulong)this.lanes);
                    if (pass == 0 && slice == 0)
                    {
                        refLane = lane;
                    }

                    int refIndex = this.IndexAlpha(pass, slice, i, (uint)pseudoRand, refLane == lane);
                    int refOffset = (this.laneLength * refLane) + refIndex;
                    this.FillBlock(this.memory, prevOffset * BlockWords, this.memory, refOffset * BlockWords, this.memory, currOffset * BlockWords, pass != 0);
                }
            }

            private int IndexAlpha(int pass, int slice, int index, uint pseudoRand, bool sameLane)
            {
                long areaSize;
                if (pass == 0)
                {
                    if (slice == 0)
                    {
                        areaSize = index - 1;
                    }
                    else if (sameLane)
                    {
                        areaSize = (slice * (long)this.segmentLength) + index - 1;
                    }
                    else
                    {
                        areaSize = (slice * (long)this.segmentLength) + (index == 0 ? -1 : 0);
                    }
                }
                else
                {
                    areaSize = sameLane
                        ? this.laneLength - this.segmentLength + index - 1
                        : this.laneLength - this.segmentLength + (index == 0 ? -1 : 0);
                }

                ulong rel = pseudoRand;
                rel = (rel * rel) >> 32;
                rel = (ulong)areaSize - 1 - (((ulong)areaSize * rel) >> 32);
                long start = 0;
                if (pass != 0)
                {
                    start = slice == SyncPoints - 1 ? 0 : (slice + 1) * (long)this.segmentLength;
                }

                return (int)((start + (long)rel) % this.laneLength);
            }

            private void NextAddresses()
            {
                this.inputBlock[6]++;
                this.FillBlock(this.zero, 0, this.inputBlock, 0, this.addressBlock, 0, false);
                this.FillBlock(this.zero, 0, this.addressBlock, 0, this.addressBlock, 0, false);
            }

            private void FillBlock(ulong[] prev, int prevOff, ulong[] refB, int refOff, ulong[] next, int nextOff, bool withXor)
            {
                var rr = this.r;
                var t = this.tmp;
                for (int k = 0; k < BlockWords; k++)
                {
                    rr[k] = refB[refOff + k] ^ prev[prevOff + k];
                    t[k] = withXor ? rr[k] ^ next[nextOff + k] : rr[k];
                }

                for (int k = 0; k < 8; k++)
                {
                    int b = 16 * k;
                    Round(rr, b, b + 1, b + 2, b + 3, b + 4, b + 5, b + 6, b + 7, b + 8, b + 9, b + 10, b + 11, b + 12, b + 13, b + 14, b + 15);
                }

                for (int k = 0; k < 8; k++)
                {
                    int b = 2 * k;
                    Round(rr, b, b + 1, b + 16, b + 17, b + 32, b + 33, b + 48, b + 49, b + 64, b + 65, b + 80, b + 81, b + 96, b + 97, b + 112, b + 113);
                }

                for (int k = 0; k < BlockWords; k++)
                {
                    next[nextOff + k] = t[k] ^ rr[k];
                }
            }

            private static void Round(ulong[] v, int v0, int v1, int v2, int v3, int v4, int v5, int v6, int v7, int v8, int v9, int v10, int v11, int v12, int v13, int v14, int v15)
            {
                GB(v, v0, v4, v8, v12);
                GB(v, v1, v5, v9, v13);
                GB(v, v2, v6, v10, v14);
                GB(v, v3, v7, v11, v15);
                GB(v, v0, v5, v10, v15);
                GB(v, v1, v6, v11, v12);
                GB(v, v2, v7, v8, v13);
                GB(v, v3, v4, v9, v14);
            }

            private static void GB(ulong[] v, int a, int b, int c, int d)
            {
                v[a] = BlaMka(v[a], v[b]);
                v[d] = RotR(v[d] ^ v[a], 32);
                v[c] = BlaMka(v[c], v[d]);
                v[b] = RotR(v[b] ^ v[c], 24);
                v[a] = BlaMka(v[a], v[b]);
                v[d] = RotR(v[d] ^ v[a], 16);
                v[c] = BlaMka(v[c], v[d]);
                v[b] = RotR(v[b] ^ v[c], 63);
            }

            private static ulong BlaMka(ulong x, ulong y) => x + y + (2 * (x & 0xFFFFFFFFUL) * (y & 0xFFFFFFFFUL));

            private static ulong RotR(ulong x, int n) => (x >> n) | (x << (64 - n));
        }
    }
}
