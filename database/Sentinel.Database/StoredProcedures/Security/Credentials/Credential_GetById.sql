CREATE PROCEDURE [security].[Credential_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [Name],
        [Description],
        [CredentialType],
        [IsEnabled],
        [CreatedAtUtc],
        [UpdatedAtUtc]
    FROM [security].[Credentials]
    WHERE [Id] = @Id;
END;
GO