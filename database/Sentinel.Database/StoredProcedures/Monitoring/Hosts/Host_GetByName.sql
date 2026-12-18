CREATE PROCEDURE [monitoring].[Host_GetByName]
    @Name NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [ProxyId],
        [Name],
        [DisplayName],
        [Description],
        [IsEnabled],
        [CreatedAtUtc]
    FROM [monitoring].[Hosts]
    WHERE [Name] = TRIM(@Name);
END;
GO