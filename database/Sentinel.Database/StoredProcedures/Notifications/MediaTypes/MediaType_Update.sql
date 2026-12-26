CREATE PROCEDURE [notifications].[MediaType_Update]
    @Id BIGINT,
    @Name NVARCHAR(128),
    @Description NVARCHAR(1024) = NULL,
    @CredentialId BIGINT = NULL,
    @ParametersJson NVARCHAR(MAX) = NULL,
    @MaxAttempts INT = 3,
    @RetryIntervalSeconds INT = 60,
    @TimeoutSeconds INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL
        THROW 58001, 'Media type name is required.', 1;

    IF @ParametersJson IS NOT NULL
        AND ISJSON(@ParametersJson) <> 1
        THROW 58003, 'Invalid media type parameters JSON.', 1;

    IF @MaxAttempts IS NULL
        OR @MaxAttempts NOT BETWEEN 1 AND 20
        THROW 58004, 'Max attempts must be between 1 and 20.', 1;

    IF @RetryIntervalSeconds IS NULL
        OR @RetryIntervalSeconds <= 0
        THROW 58005, 'Retry interval must be greater than zero.', 1;

    IF @TimeoutSeconds IS NULL
        OR @TimeoutSeconds <= 0
        THROW 58006, 'Timeout must be greater than zero.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Changed BIT = 0;
    DECLARE @UpdatedAtUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Validate optional credential.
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
        -- Lock media type.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1

            FROM [notifications].[MediaTypes]
                WITH (UPDLOCK, HOLDLOCK)

            WHERE [Id] = @Id
        )
            THROW 58012, 'Media type does not exist.', 1;

        --------------------------------------------------------
        -- Update only when configuration changes.
        --------------------------------------------------------

        UPDATE M

        SET
            [CredentialId] = @CredentialId,
            [Name] = @Name,
            [Description] = @Description,
            [ParametersJson] = @ParametersJson,
            [MaxAttempts] = @MaxAttempts,
            [RetryIntervalSeconds] = @RetryIntervalSeconds,
            [TimeoutSeconds] = @TimeoutSeconds,
            [UpdatedAtUtc] =
                CASE
                    WHEN SYSUTCDATETIME() <
                        COALESCE(
                            M.[UpdatedAtUtc],
                            M.[CreatedAtUtc]
                        )
                    THEN COALESCE(
                        M.[UpdatedAtUtc],
                        M.[CreatedAtUtc]
                    )
                    ELSE SYSUTCDATETIME()
                END

        FROM [notifications].[MediaTypes] AS M

        WHERE
            M.[Id] = @Id

            AND EXISTS
            (
                SELECT
                    @CredentialId,
                    CONVERT(VARBINARY(MAX), @Name),
                    CONVERT(VARBINARY(MAX), @Description),
                    CONVERT(VARBINARY(MAX), @ParametersJson),
                    @MaxAttempts,
                    @RetryIntervalSeconds,
                    @TimeoutSeconds

                EXCEPT

                SELECT
                    M.[CredentialId],
                    CONVERT(VARBINARY(MAX), M.[Name]),
                    CONVERT(VARBINARY(MAX), M.[Description]),
                    CONVERT(VARBINARY(MAX), M.[ParametersJson]),
                    M.[MaxAttempts],
                    M.[RetryIntervalSeconds],
                    M.[TimeoutSeconds]
            );

        IF @@ROWCOUNT > 0
            SET @Changed = 1;

        SELECT @UpdatedAtUtc = [UpdatedAtUtc]

        FROM [notifications].[MediaTypes]

        WHERE [Id] = @Id;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Changed AS [Changed],
            @UpdatedAtUtc AS [UpdatedAtUtc];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 58009, 'Media type name already exists.', 1;

        THROW;

    END CATCH;
END;
GO