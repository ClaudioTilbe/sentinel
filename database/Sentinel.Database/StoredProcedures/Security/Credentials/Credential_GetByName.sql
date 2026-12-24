CREATE PROCEDURE [security].[Credential_GetByName]
    @Name NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');

    IF @Name IS NULL
        THROW 54029, 'Credential name is required.', 1;

    SELECT
        [Id],
        [Name],
        [Description],
        [CredentialType],
        [IsEnabled],
        [CreatedAtUtc],
        [UpdatedAtUtc]
    FROM [security].[Credentials]
    WHERE [Name] = @Name;
END;
GO