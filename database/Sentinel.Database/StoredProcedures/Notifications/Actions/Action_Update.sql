CREATE PROCEDURE [notifications].[Action_Update]
    @Id BIGINT,
    @Name NVARCHAR(128),
    @EventType INT,
    @Description NVARCHAR(1024) = NULL,
    @EvaluationMode INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL
        THROW 58020, 'Action name is required.', 1;

    IF @EventType IS NULL
        OR @EventType NOT IN (1, 2)
        THROW 58021, 'Invalid action event type.', 1;

    IF @EvaluationMode IS NULL
        OR @EvaluationMode NOT IN (1, 2)
        THROW 58022, 'Invalid action evaluation mode.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @IsEnabled BIT;
    DECLARE @Changed BIT = 0;
    DECLARE @UpdatedAtUtc DATETIME2(7);
    DECLARE @CurrentEventType INT;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Validate and lock action.
        --------------------------------------------------------

        SELECT
            @IsEnabled = [IsEnabled],
            @CurrentEventType = [EventType]

        FROM [notifications].[Actions]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @IsEnabled IS NULL
            THROW 58024, 'Action does not exist.', 1;

        IF @IsEnabled = 1
            THROW 58025, 'Action must be disabled before modification.', 1;

        --------------------------------------------------------
        -- Preserve historical event semantics.
        --------------------------------------------------------

        IF @CurrentEventType <> @EventType
            AND EXISTS
            (
                SELECT 1

                FROM [notifications].[ActionOperations] AS AO

                INNER JOIN [notifications].[Alerts] AS AL
                    ON AL.[ActionOperationId] = AO.[Id]

                WHERE AO.[ActionId] = @Id
            )
            THROW 58028, 'Action event type cannot change after alerts have been generated.', 1;

        --------------------------------------------------------
        -- Update only when configuration changes.
        --------------------------------------------------------

        UPDATE A

        SET
            [Name] = @Name,
            [Description] = @Description,
            [EventType] = @EventType,
            [EvaluationMode] = @EvaluationMode,

            [UpdatedAtUtc] =
                CASE
                    WHEN SYSUTCDATETIME() <
                        COALESCE(
                            A.[UpdatedAtUtc],
                            A.[CreatedAtUtc]
                        )
                    THEN COALESCE(
                        A.[UpdatedAtUtc],
                        A.[CreatedAtUtc]
                    )
                    ELSE SYSUTCDATETIME()
                END

        FROM [notifications].[Actions] AS A

        WHERE
            A.[Id] = @Id

            AND EXISTS
            (
                SELECT
                    CONVERT(VARBINARY(MAX), @Name),
                    CONVERT(VARBINARY(MAX), @Description),
                    @EventType,
                    @EvaluationMode

                EXCEPT

                SELECT
                    CONVERT(VARBINARY(MAX), A.[Name]),
                    CONVERT(VARBINARY(MAX), A.[Description]),
                    A.[EventType],
                    A.[EvaluationMode]
            );

        IF @@ROWCOUNT > 0
            SET @Changed = 1;

        SELECT @UpdatedAtUtc = [UpdatedAtUtc]

        FROM [notifications].[Actions]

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
            THROW 58023, 'Action name already exists.', 1;

        THROW;

    END CATCH;
END;
GO