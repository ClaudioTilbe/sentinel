CREATE PROCEDURE [monitoring].[Host_GetById]
    @Id BIGINT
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
    WHERE [Id] = @Id;
END;
GO