CREATE PROCEDURE [monitoring].[Item_Disable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [monitoring].[Items]
    SET [IsEnabled] = 0
    WHERE [Id] = @Id
        AND [TemplateId] IS NULL;

    IF @@ROWCOUNT = 0
    BEGIN

        IF EXISTS
        (
            SELECT 1
            FROM [monitoring].[Items]
            WHERE [Id] = @Id
                AND [TemplateId] IS NOT NULL
        )
            THROW 51046, 'Inherited items must be managed through their template.', 1;

        THROW 51045, 'Item not found.', 1;

    END;
END;
GO