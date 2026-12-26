CREATE PROCEDURE [notifications].[UserMedia_Create]
    @UserId BIGINT,
    @MediaTypeId BIGINT,
    @Destination NVARCHAR(512),
    @MinimumSeverity INT = 1,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Destination = NULLIF(TRIM(@Destination), N'');

    IF @Destination IS NULL
        THROW 58013, 'Destination is required.', 1;

    IF @MinimumSeverity IS NULL
        OR @MinimumSeverity NOT IN (1, 2, 3, 4, 5)
        THROW 58014, 'Invalid minimum severity.', 1;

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
        -- Validate user.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1

            FROM [security].[Users] WITH (HOLDLOCK)

            WHERE [Id] = @UserId
        )
            THROW 58015, 'Notification user does not exist.', 1;

        --------------------------------------------------------
        -- Validate media type.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1

            FROM [notifications].[MediaTypes] WITH (HOLDLOCK)

            WHERE [Id] = @MediaTypeId
        )
            THROW 58012, 'Media type does not exist.', 1;

        --------------------------------------------------------
        -- Create user media.
        --------------------------------------------------------

        INSERT INTO [notifications].[UserMedia]
        (
            [UserId],
            [MediaTypeId],
            [Destination],
            [MinimumSeverity],
            [IsEnabled]
        )
        VALUES
        (
            @UserId,
            @MediaTypeId,
            @Destination,
            @MinimumSeverity,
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
            THROW 58016, 'User media destination already exists.', 1;

        THROW;

    END CATCH;
END;
GO