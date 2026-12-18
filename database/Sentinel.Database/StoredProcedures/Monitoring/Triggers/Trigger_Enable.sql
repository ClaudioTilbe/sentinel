CREATE PROCEDURE [monitoring].[Trigger_Enable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY

        BEGIN TRANSACTION;

        DECLARE @TriggerId BIGINT;
        DECLARE @HostId BIGINT;
        DECLARE @TemplateId BIGINT;

        SELECT
            @TriggerId = [Id],
            @HostId = [HostId],
            @TemplateId = [TemplateId]
        FROM [monitoring].[Triggers] WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @Id;

        IF @TriggerId IS NULL
            THROW 51057, 'Trigger not found.', 1;

        IF @TemplateId IS NOT NULL
            THROW 51058, 'Inherited triggers must be managed through their template.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[TriggerItems] WITH (UPDLOCK, HOLDLOCK)
            WHERE [TriggerId] = @Id
        )
            THROW 51059, 'Trigger must have at least one associated item.', 1;

        IF EXISTS
        (
            SELECT 1
            FROM [monitoring].[TriggerItems] AS [TI]

            INNER JOIN [monitoring].[Items] AS [I]
                ON [I].[Id] = [TI].[ItemId]

            WHERE [TI].[TriggerId] = @Id
                AND @HostId IS NOT NULL
                AND [I].[HostId] <> @HostId
        )
            THROW 51060, 'Trigger contains items belonging to another host.', 1;

        IF EXISTS
        (
            SELECT 1
            FROM [monitoring].[TriggerItems] AS [TI]

            INNER JOIN [monitoring].[Items] AS [I]
                ON [I].[Id] = [TI].[ItemId]

            WHERE [TI].[TriggerId] = @Id
                AND [I].[ValueType] = 4
        )
            THROW 51061, 'Trigger contains unsupported item value types.', 1;

        UPDATE [monitoring].[Triggers]
        SET [IsEnabled] = 1
        WHERE [Id] = @Id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO