CREATE PROCEDURE [notifications].[ActionOperation_Disable]
    @ActionId BIGINT,
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @ActionIsEnabled BIT;
    DECLARE @Changed BIT = 0;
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
        -- Disable operation.
        --------------------------------------------------------

        UPDATE [notifications].[ActionOperations]

        SET [IsEnabled] = 0

        WHERE
            [Id] = @Id
            AND [ActionId] = @ActionId
            AND [IsEnabled] = 1;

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
            CAST(0 AS BIT) AS [IsEnabled],
            @Changed AS [Changed];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO