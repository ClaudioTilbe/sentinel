using Sentinel.Domain.Enums.Security;

namespace Sentinel.Domain.Entities.Security;

public class Credential
{
    public long Id { get; set; }

    public string Name { get; set; } = string.Empty;

    public string? Description { get; set; }

    public CredentialType CredentialType { get; set; }

    public byte[] EncryptedPayload { get; set; }
        = Array.Empty<byte>();

    public string EncryptionKeyId { get; set; }
        = string.Empty;

    public int EncryptionVersion { get; set; }

    public bool IsEnabled { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }
}