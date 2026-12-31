namespace Sentinel.Domain.Enums.Security;

public enum CredentialType
{
    SnmpCommunity = 1,
    SnmpV3 = 2,
    UsernamePassword = 3,
    ApiKey = 4,
    BearerToken = 5,
    SshPrivateKey = 6,
    PreSharedKey = 7,
    ClientCertificate = 8
}