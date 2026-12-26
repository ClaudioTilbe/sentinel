CREATE PROCEDURE [notifications].[ActionCondition_Update]
    @ActionId BIGINT,
    @Id BIGINT,
    @ConditionType INT,
    @Operator INT,
    @SeverityValue INT = NULL,
    @HostId BIGINT = NULL,
    @HostGroupId BIGINT = NULL,
    @TriggerId BIGINT = NULL,
    @TextValue NVARCHAR(512) = NULL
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
        -- Validate condition ownership.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1

            FROM [notifications].[ActionConditions]
                WITH (UPDLOCK, HOLDLOCK)

            WHERE
                [Id] = @Id
                AND [ActionId] = @ActionId
        )
            THROW 58035, 'Action condition does not exist.', 1;

        --------------------------------------------------------
        -- Validate new configuration.
        --------------------------------------------------------

        EXEC [notifications].[ActionCondition_Validate]
            @ConditionType = @ConditionType,
            @Operator = @Operator,
            @SeverityValue = @SeverityValue,
            @HostId = @HostId,
            @HostGroupId = @HostGroupId,
            @TriggerId = @TriggerId,
            @TextValue = @TextValue;

        --------------------------------------------------------
        -- Prevent duplicate conditions.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1

            FROM [notifications].[ActionConditions] AS AC

            WHERE
                AC.[ActionId] = @ActionId
                AND AC.[Id] <> @Id

                AND NOT EXISTS
                (
                    SELECT
                        @ConditionType,
                        @Operator,
                        @SeverityValue,
                        @HostId,
                        @HostGroupId,
                        @TriggerId,
                        CONVERT(VARBINARY(MAX), @TextValue)

                    EXCEPT

                    SELECT
                        AC.[ConditionType],
                        AC.[Operator],
                        AC.[SeverityValue],
                        AC.[HostId],
                        AC.[HostGroupId],
                        AC.[TriggerId],
                        CONVERT(VARBINARY(MAX), AC.[TextValue])
                )
        )
            THROW 58034, 'Equivalent action condition already exists.', 1;

        --------------------------------------------------------
        -- Update only when configuration changes.
        --------------------------------------------------------

        UPDATE AC

        SET
            [ConditionType] = @ConditionType,
            [Operator] = @Operator,
            [SeverityValue] = @SeverityValue,
            [HostId] = @HostId,
            [HostGroupId] = @HostGroupId,
            [TriggerId] = @TriggerId,
            [TextValue] = @TextValue

        FROM [notifications].[ActionConditions] AS AC

        WHERE
            AC.[Id] = @Id
            AND AC.[ActionId] = @ActionId

            AND EXISTS
            (
                SELECT
                    @ConditionType,
                    @Operator,
                    @SeverityValue,
                    @HostId,
                    @HostGroupId,
                    @TriggerId,
                    CONVERT(VARBINARY(MAX), @TextValue)

                EXCEPT

                SELECT
                    AC.[ConditionType],
                    AC.[Operator],
                    AC.[SeverityValue],
                    AC.[HostId],
                    AC.[HostGroupId],
                    AC.[TriggerId],
                    CONVERT(VARBINARY(MAX), AC.[TextValue])
            );

        IF @@ROWCOUNT > 0
            SET @Changed = 1;

        --------------------------------------------------------
        -- Update parent action only when condition changes.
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

        THROW;

    END CATCH;
END;
GO