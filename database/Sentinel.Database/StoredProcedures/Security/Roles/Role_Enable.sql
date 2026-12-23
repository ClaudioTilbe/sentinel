CREATE PROCEDURE [security].[Role_Enable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [security].[Roles]
    SET
        [IsEnabled] = 1
    WHERE [Id] = @Id;

    IF @@ROWCOUNT = 0
        THROW 54018, 'Role does not exist.', 1;
END;
GO