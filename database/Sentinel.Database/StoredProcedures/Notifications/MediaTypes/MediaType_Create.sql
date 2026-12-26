CREATE PROCEDURE [notifications].[MediaType_Create]
    @Name NVARCHAR(128),
    @ChannelType INT,
    @Description NVARCHAR(1024) = NULL,
    @CredentialId BIGINT = NULL,
    @ParametersJson NVARCHAR(MAX) = NULL,
    @MaxAttempts INT = 3,
    @RetryIntervalSeconds INT = 60,
    @TimeoutSeconds INT = 30,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL
        THROW 58001, 'Media type name is required.', 1;

    IF @ChannelType IS NULL
        OR @ChannelType NOT IN (1, 2, 3, 4, 5, 6)
        THROW 58002, 'Invalid notification channel type.', 1;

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

    IF @IsEnabled IS NULL
        THROW 58007, 'Enabled flag is required.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Id BIGINT;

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
        -- Create media type.
        --------------------------------------------------------

        INSERT INTO [notifications].[MediaTypes]
        (
            [CredentialId],
            [Name],
            [Description],
            [ChannelType],
            [ParametersJson],
            [MaxAttempts],
            [RetryIntervalSeconds],
            [TimeoutSeconds],
            [IsEnabled]
        )
        VALUES
        (
            @CredentialId,
            @Name,
            @Description,
            @ChannelType,
            @ParametersJson,
            @MaxAttempts,
            @RetryIntervalSeconds,
            @TimeoutSeconds,
            @IsEnabled
        );

        SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT @Id AS [Id];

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