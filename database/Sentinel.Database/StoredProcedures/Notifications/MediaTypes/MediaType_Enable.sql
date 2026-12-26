CREATE PROCEDURE [notifications].[MediaType_Enable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @CredentialId BIGINT;
    DECLARE @IsEnabled BIT;
    DECLARE @Changed BIT = 0;
    DECLARE @UpdatedAtUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Retrieve and lock media type.
        --------------------------------------------------------

        SELECT
            @CredentialId = [CredentialId],
            @IsEnabled = [IsEnabled]

        FROM [notifications].[MediaTypes]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @IsEnabled IS NULL
            THROW 58012, 'Media type does not exist.', 1;

        --------------------------------------------------------
        -- Validate associated credential.
        --------------------------------------------------------

        IF @CredentialId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1

                FROM [security].[Credentials]
                    WITH (UPDLOCK, HOLDLOCK)

                WHERE
                    [Id] = @CredentialId
                    AND [IsEnabled] = 1
            )
            THROW 58008, 'Credential does not exist or is disabled.', 1;

        --------------------------------------------------------
        -- Enable media type.
        --------------------------------------------------------

        IF @IsEnabled = 0
        BEGIN

            UPDATE [notifications].[MediaTypes]

            SET
                [IsEnabled] = 1,
                [UpdatedAtUtc] =
                    CASE
                        WHEN SYSUTCDATETIME() <
                            COALESCE(
                                [UpdatedAtUtc],
                                [CreatedAtUtc]
                            )
                        THEN COALESCE(
                            [UpdatedAtUtc],
                            [CreatedAtUtc]
                        )
                        ELSE SYSUTCDATETIME()
                    END

            WHERE [Id] = @Id;

            SET @Changed = 1;

        END;

        SELECT @UpdatedAtUtc = [UpdatedAtUtc]

        FROM [notifications].[MediaTypes]

        WHERE [Id] = @Id;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            CAST(1 AS BIT) AS [IsEnabled],
            @Changed AS [Changed],
            @UpdatedAtUtc AS [UpdatedAtUtc];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO