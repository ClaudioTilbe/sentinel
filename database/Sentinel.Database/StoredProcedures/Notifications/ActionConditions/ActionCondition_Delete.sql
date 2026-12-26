CREATE PROCEDURE [notifications].[ActionCondition_Delete]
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
        -- Delete condition.
        --------------------------------------------------------

        DELETE FROM [notifications].[ActionConditions]

        WHERE
            [Id] = @Id
            AND [ActionId] = @ActionId;

        IF @@ROWCOUNT = 0
            THROW 58035, 'Action condition does not exist.', 1;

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
            THROW 58036, 'Action condition has existing dependencies.', 1;

        THROW;

    END CATCH;
END;
GO