CREATE PROCEDURE [notifications].[ActionOperation_Create]
    @ActionId BIGINT,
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
    DECLARE @Id BIGINT;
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
        -- Validate operation configuration.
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
        )
            THROW 58044, 'Operation execution order already exists.', 1;

        --------------------------------------------------------
        -- Create operation.
        --------------------------------------------------------

        INSERT INTO [notifications].[ActionOperations]
        (
            [ActionId],
            [MediaTypeId],
            [UserId],
            [Destination],
            [SubjectTemplate],
            [MessageTemplate],
            [ExecutionOrder],
            [DelaySeconds],
            [IsEnabled]
        )
        VALUES
        (
            @ActionId,
            @MediaTypeId,
            @UserId,
            @Destination,
            @SubjectTemplate,
            @MessageTemplate,
            @ExecutionOrder,
            @DelaySeconds,
            @IsEnabled
        );

        SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());
        SET @NowUtc = SYSUTCDATETIME();

        --------------------------------------------------------
        -- Update parent action timestamp.
        --------------------------------------------------------

        UPDATE [notifications].[Actions]

        SET [UpdatedAtUtc] =
            CASE
                WHEN @NowUtc <
                    COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                THEN COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                ELSE @NowUtc
            END

        WHERE [Id] = @ActionId;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT @Id AS [Id];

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