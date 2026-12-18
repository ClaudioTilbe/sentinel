CREATE PROCEDURE [monitoring].[HostGroup_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [Name],
        [Description]
    FROM [monitoring].[HostGroups]
    WHERE [Id] = @Id;
END;
GO