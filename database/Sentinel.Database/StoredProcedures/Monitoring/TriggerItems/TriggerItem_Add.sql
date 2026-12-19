CREATE PROCEDURE [monitoring].[TriggerItem_Add]
    @TriggerId BIGINT,
    @ItemId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY

        BEGIN TRANSACTION;

        DECLARE @ExistingTriggerId BIGINT;
        DECLARE @TriggerHostId BIGINT;
        DECLARE @TemplateId BIGINT;

        SELECT
            @ExistingTriggerId = [Id],
            @TriggerHostId = [HostId],
            @TemplateId = [TemplateId]
        FROM [monitoring].[Triggers] WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @TriggerId;

        IF @ExistingTriggerId IS NULL
            THROW 51057, 'Trigger not found.', 1;

        IF @TemplateId IS NOT NULL
            THROW 51058, 'Inherited triggers must be managed through their template.', 1;

        DECLARE @ItemHostId BIGINT;
        DECLARE @ValueType INT;

        SELECT
            @ItemHostId = [HostId],
            @ValueType = [ValueType]
        FROM [monitoring].[Items] WITH (HOLDLOCK)
        WHERE [Id] = @ItemId;

        IF @ItemHostId IS NULL
            THROW 51045, 'Item not found.', 1;

        IF @TriggerHostId IS NOT NULL
            AND @TriggerHostId <> @ItemHostId
            THROW 51060, 'Item belongs to another host.', 1;

        IF @ValueType = 4
            THROW 51061, 'Unsupported item value type.', 1;

        INSERT INTO [monitoring].[TriggerItems]
        (
            [TriggerId],
            [ItemId]
        )
        VALUES
        (
            @TriggerId,
            @ItemId
        );

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 51062, 'Item is already associated with this trigger.', 1;

        THROW;

    END CATCH;
END;
GO