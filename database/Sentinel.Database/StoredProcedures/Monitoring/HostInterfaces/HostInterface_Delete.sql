CREATE PROCEDURE [monitoring].[HostInterface_Delete]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [monitoring].[HostInterfaces]
        WHERE [Id] = @Id
    )
        THROW 51019, 'Host interface not found.', 1;

    IF EXISTS
    (
        SELECT 1
        FROM [monitoring].[Items]
        WHERE [HostInterfaceId] = @Id
    )
        THROW 51020, 'Host interface is associated with one or more items.', 1;

    BEGIN TRY

        DELETE FROM [monitoring].[HostInterfaces]
        WHERE [Id] = @Id;

        IF @@ROWCOUNT = 0
            THROW 51019, 'Host interface not found.', 1;

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() = 547
            THROW 51021, 'Host interface has dependent records and cannot be deleted.', 1;

        THROW;

    END CATCH;
END;
GO