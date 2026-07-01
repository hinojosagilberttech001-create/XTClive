using System;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace XPlus.Cryptography.Pqc
{
    /// <summary>
    /// Placeholder signer for X+ / Cryptex integration.
    ///
    /// IMPORTANT:
    /// - This is not a real ML-DSA implementation.
    /// - It provides a deterministic simulation string for integration wiring only.
    /// - Replace with a vetted FIPS 204 implementation before production use.
    /// </summary>
    public sealed class PqcSigner
    {
        private readonly byte[] _privateKey;

        public PqcSigner(byte[] privateKeySeed)
        {
            _privateKey = privateKeySeed ?? throw new ArgumentNullException(nameof(privateKeySeed));
            if (_privateKey.Length == 0)
            {
                throw new ArgumentException("Private key seed must not be empty.", nameof(privateKeySeed));
            }
        }

        /// <summary>
        /// Signs a JSON-serializable payload with domain separation.
        /// Returns a simulation signature string consumed by X+ envelope provenance.
        /// </summary>
        public string SignJson<T>(T data, string context = "xplus-json-output")
        {
            string json = JsonSerializer.Serialize(data, new JsonSerializerOptions { WriteIndented = false });
            byte[] payload = Encoding.UTF8.GetBytes(json + "|" + context);

            byte[] combined = new byte[_privateKey.Length + payload.Length];
            Buffer.BlockCopy(_privateKey, 0, combined, 0, _privateKey.Length);
            Buffer.BlockCopy(payload, 0, combined, _privateKey.Length, payload.Length);

            byte[] digest = SHA256.HashData(combined);
            string hex = Convert.ToHexString(digest).ToLowerInvariant();

            return $"pqc-sim-sha256:{hex}:ML-DSA-65:hedged";
        }

        /// <summary>
        /// Verifies a simulation signature format.
        /// Replace with cryptographic verification in production.
        /// </summary>
        public bool VerifyJson<T>(T data, string signature, string publicKey)
        {
            if (string.IsNullOrWhiteSpace(signature))
            {
                return false;
            }

            return signature.StartsWith("pqc-sim-sha256:", StringComparison.Ordinal);
        }
    }
}
