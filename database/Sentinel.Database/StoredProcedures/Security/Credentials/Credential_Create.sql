CREATE PROCEDURE [security].[Credential_Create]
    @Name NVARCHAR(128),
    @CredentialType INT,
    @EncryptedPayload VARBINARY(MAX),
    @EncryptionKeyId NVARCHAR(128),
    @EncryptionVersion INT,
    @Description NVARCHAR(1024) = NULL,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');
    SET @EncryptionKeyId =
        NULLIF(TRIM(@EncryptionKeyId), N'');

    IF @Name IS NULL
        THROW 54029, 'Credential name is required.', 1;

    IF @CredentialType IS NULL
        OR @CredentialType NOT IN (1, 2, 3, 4, 5, 6, 7, 8)
        THROW 54030, 'Invalid credential type.', 1;

    IF @EncryptedPayload IS NULL
        OR DATALENGTH(@EncryptedPayload) = 0
        THROW 54031, 'Encrypted payload is required.', 1;

    IF @EncryptionKeyId IS NULL
        THROW 54032, 'Encryption key identifier is required.', 1;

    IF @EncryptionVersion IS NULL
        OR @EncryptionVersion <= 0
        THROW 54033, 'Invalid encryption version.', 1;

    IF @IsEnabled IS NULL
        THROW 54005, 'Enabled status is required.', 1;

    BEGIN TRY

        INSERT INTO [security].[Credentials]
        (
            [Name],
            [Description],
            [CredentialType],
            [EncryptedPayload],
            [EncryptionKeyId],
            [EncryptionVersion],
            [IsEnabled]
        )
        OUTPUT
            INSERTED.[Id]
        VALUES
        (
            @Name,
            @Description,
            @CredentialType,
            @EncryptedPayload,
            @EncryptionKeyId,
            @EncryptionVersion,
            @IsEnabled
        );

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 54034, 'Credential name already exists.', 1;

        THROW;

    END CATCH;
END;
GO