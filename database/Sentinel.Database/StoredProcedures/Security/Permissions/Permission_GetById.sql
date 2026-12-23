CREATE PROCEDURE [security].[Permission_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [Code],
        [Name],
        [Description],
        [Module]
    FROM [security].[Permissions]
    WHERE [Id] = @Id;
END;
GO