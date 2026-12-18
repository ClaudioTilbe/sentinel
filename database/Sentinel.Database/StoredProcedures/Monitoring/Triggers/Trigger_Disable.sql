CREATE PROCEDURE [monitoring].[Trigger_Disable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [monitoring].[Triggers]
    SET [IsEnabled] = 0
    WHERE [Id] = @Id
        AND [TemplateId] IS NULL;

    IF @@ROWCOUNT = 0
    BEGIN

        IF EXISTS
        (
            SELECT 1
            FROM [monitoring].[Triggers]
            WHERE [Id] = @Id
                AND [TemplateId] IS NOT NULL
        )
            THROW 51058, 'Inherited triggers must be managed through their template.', 1;

        THROW 51057, 'Trigger not found.', 1;

    END;
END;
GO