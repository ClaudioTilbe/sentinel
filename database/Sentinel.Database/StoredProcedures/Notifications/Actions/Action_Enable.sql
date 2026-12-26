CREATE PROCEDURE [notifications].[Action_Enable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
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
        -- Validate and lock action.
        --------------------------------------------------------

        SELECT @IsEnabled = [IsEnabled]

        FROM [notifications].[Actions]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @IsEnabled IS NULL
            THROW 58024, 'Action does not exist.', 1;

        --------------------------------------------------------
        -- Validate action conditions.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1

            FROM [notifications].[ActionConditions]

            WHERE [ActionId] = @Id
        )
            THROW 58026, 'Action requires at least one condition.', 1;

        --------------------------------------------------------
        -- Validate enabled operations.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1

            FROM [notifications].[ActionOperations]

            WHERE
                [ActionId] = @Id
                AND [IsEnabled] = 1
        )
            THROW 58027, 'Action requires at least one enabled operation.', 1;

        --------------------------------------------------------
        -- Enable action.
        --------------------------------------------------------

        IF @IsEnabled = 0
        BEGIN

            UPDATE [notifications].[Actions]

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

        FROM [notifications].[Actions]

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