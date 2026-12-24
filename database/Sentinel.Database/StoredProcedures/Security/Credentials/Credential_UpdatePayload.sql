CREATE PROCEDURE [security].[Credential_UpdatePayload]
    @Id BIGINT,
    @EncryptedPayload VARBINARY(MAX),
    @EncryptionKeyId NVARCHAR(128),
    @EncryptionVersion INT,
    @ExpectedUpdatedAtUtc DATETIME2(7)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @EncryptionKeyId =
        NULLIF(TRIM(@EncryptionKeyId), N'');

    IF @EncryptedPayload IS NULL
        OR DATALENGTH(@EncryptedPayload) = 0
        THROW 54031, 'Encrypted payload is required.', 1;

    IF @EncryptionKeyId IS NULL
        THROW 54032, 'Encryption key identifier is required.', 1;

    IF @EncryptionVersion IS NULL
        OR @EncryptionVersion <= 0
        THROW 54033, 'Invalid encryption version.', 1;

    DECLARE @ExistingId BIGINT;
    DECLARE @CurrentUpdatedAtUtc DATETIME2(7);
    DECLARE @CreatedAtUtc DATETIME2(7);
    DECLARE @NewUpdatedAtUtc DATETIME2(7);
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @ExistingId = [Id],
            @CurrentUpdatedAtUtc = [UpdatedAtUtc],
            @CreatedAtUtc = [CreatedAtUtc]
        FROM [security].[Credentials]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @Id;

        IF @ExistingId IS NULL
            THROW 54035, 'Credential does not exist.', 1;

        IF
        (
            @CurrentUpdatedAtUtc IS NULL
            AND @ExpectedUpdatedAtUtc IS NOT NULL
        )
        OR
        (
            @CurrentUpdatedAtUtc IS NOT NULL
            AND @ExpectedUpdatedAtUtc IS NULL
        )
        OR
        (
            @CurrentUpdatedAtUtc <> @ExpectedUpdatedAtUtc
        )
            THROW 54036, 'Credential has been modified concurrently.', 1;

        SET @NewUpdatedAtUtc = SYSUTCDATETIME();

        IF @NewUpdatedAtUtc <=
            COALESCE(@CurrentUpdatedAtUtc, @CreatedAtUtc)
        BEGIN

            SET @NewUpdatedAtUtc =
                DATEADD
                (
                    NANOSECOND,
                    100,
                    COALESCE(@CurrentUpdatedAtUtc, @CreatedAtUtc)
                );

        END;

        UPDATE [security].[Credentials]
        SET
            [EncryptedPayload] = @EncryptedPayload,
            [EncryptionKeyId] = @EncryptionKeyId,
            [EncryptionVersion] = @EncryptionVersion,
            [UpdatedAtUtc] = @NewUpdatedAtUtc
        WHERE [Id] = @Id;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [CredentialId],
            @NewUpdatedAtUtc AS [UpdatedAtUtc];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        THROW;

    END CATCH;
END;
GO