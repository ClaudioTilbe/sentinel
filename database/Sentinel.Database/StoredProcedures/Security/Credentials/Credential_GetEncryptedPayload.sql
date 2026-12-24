CREATE PROCEDURE [security].[Credential_GetEncryptedPayload]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [CredentialType],
        [EncryptedPayload],
        [EncryptionKeyId],
        [EncryptionVersion],
        [UpdatedAtUtc]
    FROM [security].[Credentials]
    WHERE
        [Id] = @Id
        AND [IsEnabled] = 1;
END;
GO