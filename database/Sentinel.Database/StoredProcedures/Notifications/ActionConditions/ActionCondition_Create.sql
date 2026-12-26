CREATE PROCEDURE [notifications].[ActionCondition_Create]
    @ActionId BIGINT,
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
    DECLARE @Id BIGINT;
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
        -- Validate condition configuration.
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
        -- Create condition.
        --------------------------------------------------------

        INSERT INTO [notifications].[ActionConditions]
        (
            [ActionId],
            [ConditionType],
            [Operator],
            [SeverityValue],
            [HostId],
            [HostGroupId],
            [TriggerId],
            [TextValue]
        )
        VALUES
        (
            @ActionId,
            @ConditionType,
            @Operator,
            @SeverityValue,
            @HostId,
            @HostGroupId,
            @TriggerId,
            @TextValue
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

        THROW;

    END CATCH;
END;
GO