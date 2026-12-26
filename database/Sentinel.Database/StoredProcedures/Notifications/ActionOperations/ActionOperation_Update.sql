CREATE PROCEDURE [notifications].[ActionOperation_Update]
    @ActionId BIGINT,
    @Id BIGINT,
    @MediaTypeId BIGINT,
    @MessageTemplate NVARCHAR(MAX),
    @UserId BIGINT = NULL,
    @Destination NVARCHAR(512) = NULL,
    @SubjectTemplate NVARCHAR(512) = NULL,
    @ExecutionOrder INT = 1,
    @DelaySeconds INT = 0,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @ActionIsEnabled BIT;
    DECLARE @Changed BIT = 0;
    DECLARE @NowUtc DATETIME2(7);

    SET @Destination = TRIM(@Destination);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Validate and lock parent action.
        --------------------------------------------------------

        SELECT @ActionIsEnabled = [IsEnabled]

        FROM [notifications].[Actions]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @ActionId;

        IF @ActionIsEnabled IS NULL
            THROW 58024, 'Action does not exist.', 1;

        IF @ActionIsEnabled = 1
            THROW 58025, 'Action must be disabled before modification.', 1;

        --------------------------------------------------------
        -- Validate operation ownership.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1

            FROM [notifications].[ActionOperations]
                WITH (UPDLOCK, HOLDLOCK)

            WHERE
                [Id] = @Id
                AND [ActionId] = @ActionId
        )
            THROW 58045, 'Action operation does not exist.', 1;

        --------------------------------------------------------
        -- Validate new configuration.
        --------------------------------------------------------

        EXEC [notifications].[ActionOperation_Validate]
            @MediaTypeId = @MediaTypeId,
            @MessageTemplate = @MessageTemplate,
            @UserId = @UserId,
            @Destination = @Destination,
            @ExecutionOrder = @ExecutionOrder,
            @DelaySeconds = @DelaySeconds,
            @IsEnabled = @IsEnabled;

        --------------------------------------------------------
        -- Validate execution order uniqueness.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1

            FROM [notifications].[ActionOperations]

            WHERE
                [ActionId] = @ActionId
                AND [ExecutionOrder] = @ExecutionOrder
                AND [Id] <> @Id
        )
            THROW 58044, 'Operation execution order already exists.', 1;

        --------------------------------------------------------
        -- Update operation only when configuration changes.
        --------------------------------------------------------

        UPDATE AO

        SET
            [MediaTypeId] = @MediaTypeId,
            [UserId] = @UserId,
            [Destination] = @Destination,
            [SubjectTemplate] = @SubjectTemplate,
            [MessageTemplate] = @MessageTemplate,
            [ExecutionOrder] = @ExecutionOrder,
            [DelaySeconds] = @DelaySeconds,
            [IsEnabled] = @IsEnabled

        FROM [notifications].[ActionOperations] AS AO

        WHERE
            AO.[Id] = @Id
            AND AO.[ActionId] = @ActionId

            AND EXISTS
            (
                SELECT
                    @MediaTypeId,
                    @UserId,
                    CONVERT(VARBINARY(MAX), @Destination),
                    CONVERT(VARBINARY(MAX), @SubjectTemplate),
                    CONVERT(VARBINARY(MAX), @MessageTemplate),
                    @ExecutionOrder,
                    @DelaySeconds,
                    @IsEnabled

                EXCEPT

                SELECT
                    AO.[MediaTypeId],
                    AO.[UserId],
                    CONVERT(VARBINARY(MAX), AO.[Destination]),
                    CONVERT(VARBINARY(MAX), AO.[SubjectTemplate]),
                    CONVERT(VARBINARY(MAX), AO.[MessageTemplate]),
                    AO.[ExecutionOrder],
                    AO.[DelaySeconds],
                    AO.[IsEnabled]
            );

        IF @@ROWCOUNT > 0
            SET @Changed = 1;

        --------------------------------------------------------
        -- Update parent action timestamp.
        --------------------------------------------------------

        IF @Changed = 1
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [notifications].[Actions]

            SET [UpdatedAtUtc] =
                CASE
                    WHEN @NowUtc <
                        COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                    THEN COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                    ELSE @NowUtc
                END

            WHERE [Id] = @ActionId;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @ActionId AS [ActionId],
            @Changed AS [Changed];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 58044, 'Operation execution order already exists.', 1;

        THROW;

    END CATCH;
END;
GO