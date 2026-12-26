CREATE PROCEDURE [notifications].[ActionOperation_Delete]
    @ActionId BIGINT,
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @ActionIsEnabled BIT;
    DECLARE @NowUtc DATETIME2(7);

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
        -- Validate operation.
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
        -- Protect alert history.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1

            FROM [notifications].[Alerts] WITH (HOLDLOCK)

            WHERE [ActionOperationId] = @Id
        )
            THROW 58046, 'Action operation has existing alert history.', 1;

        --------------------------------------------------------
        -- Delete operation.
        --------------------------------------------------------

        DELETE FROM [notifications].[ActionOperations]

        WHERE
            [Id] = @Id
            AND [ActionId] = @ActionId;

        --------------------------------------------------------
        -- Update parent action timestamp.
        --------------------------------------------------------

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

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @ActionId AS [ActionId];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() = 547
            THROW 58047, 'Action operation has existing dependencies.', 1;

        THROW;

    END CATCH;
END;
GO