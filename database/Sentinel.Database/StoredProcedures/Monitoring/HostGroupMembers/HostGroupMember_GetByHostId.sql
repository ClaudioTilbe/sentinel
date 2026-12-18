CREATE PROCEDURE [monitoring].[HostGroupMember_GetByHostId]
    @HostId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [HGM].[HostId],
        [HGM].[HostGroupId],
        [HG].[Name],
        [HG].[Description]
    FROM [monitoring].[HostGroupMembers] AS [HGM]
    INNER JOIN [monitoring].[HostGroups] AS [HG]
        ON [HG].[Id] = [HGM].[HostGroupId]
    WHERE [HGM].[HostId] = @HostId
    ORDER BY
        [HG].[Name],
        [HG].[Id];
END;
GO