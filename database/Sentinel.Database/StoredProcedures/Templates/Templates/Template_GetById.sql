CREATE PROCEDURE [templates].[Template_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [Name],
        [DisplayName],
        [Description],
        [Version],
        [IsEnabled],
        [CreatedAtUtc],
        [UpdatedAtUtc]
    FROM [templates].[Templates]
    WHERE [Id] = @Id;
END;
GO