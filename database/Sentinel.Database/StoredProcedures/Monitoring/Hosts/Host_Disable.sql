CREATE PROCEDURE [monitoring].[Host_Disable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [monitoring].[Hosts]
    SET [IsEnabled] = 0
    WHERE [Id] = @Id;

    IF @@ROWCOUNT = 0
        THROW 51006, 'Host not found.', 1;
END;
GO