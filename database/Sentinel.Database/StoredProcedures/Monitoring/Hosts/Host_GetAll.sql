CREATE PROCEDURE [monitoring].[Host_GetAll]
    @Search NVARCHAR(256) = NULL,
    @IsEnabled BIT = NULL,
    @HostGroupId BIGINT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50,
    @ProxyId BIGINT = NULL,
    @DirectMonitoringOnly BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 51004, 'Page number must be greater than zero.', 1;

    IF @PageSize IS NULL OR @PageSize NOT BETWEEN 1 AND 500
        THROW 51005, 'Page size must be between 1 and 500.', 1;

    IF @DirectMonitoringOnly IS NULL
        THROW 51009, 'Direct monitoring filter is required.', 1;

    IF @DirectMonitoringOnly = 1 AND @ProxyId IS NOT NULL
        THROW 51010, 'Proxy and direct monitoring filters are incompatible.', 1;

    SET @Search = NULLIF(TRIM(@Search), N'');

    DECLARE @SearchPattern NVARCHAR(1024);

    IF @Search IS NOT NULL
    BEGIN
        SET @SearchPattern = N'%' +
            REPLACE(
                REPLACE(
                    REPLACE(
                        REPLACE(@Search, N'\', N'\\'),
                        N'%', N'\%'
                    ),
                    N'_', N'\_'
                ),
                N'[', N'\['
            ) + N'%';
    END;

    DECLARE @Offset BIGINT =
        (CONVERT(BIGINT, @PageNumber) - 1) * @PageSize;

    SELECT
        [H].[Id],
        [H].[ProxyId],
        [H].[Name],
        [H].[DisplayName],
        [H].[Description],
        [H].[IsEnabled],
        [H].[CreatedAtUtc]
    FROM [monitoring].[Hosts] AS [H]
    WHERE
        (
            @IsEnabled IS NULL
            OR [H].[IsEnabled] = @IsEnabled
        )
        AND
        (
            @Search IS NULL
            OR [H].[Name] LIKE @SearchPattern ESCAPE N'\'
            OR [H].[DisplayName] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @HostGroupId IS NULL
            OR EXISTS
            (
                SELECT 1
                FROM [monitoring].[HostGroupMembers] AS [HGM]
                WHERE [HGM].[HostId] = [H].[Id]
                    AND [HGM].[HostGroupId] = @HostGroupId
            )
        )
        AND
        (
            @ProxyId IS NULL
            OR [H].[ProxyId] = @ProxyId
        )
        AND
        (
            @DirectMonitoringOnly = 0
            OR [H].[ProxyId] IS NULL
        )
    ORDER BY
        [H].[Name],
        [H].[Id]
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [monitoring].[Hosts] AS [H]
    WHERE
        (
            @IsEnabled IS NULL
            OR [H].[IsEnabled] = @IsEnabled
        )
        AND
        (
            @Search IS NULL
            OR [H].[Name] LIKE @SearchPattern ESCAPE N'\'
            OR [H].[DisplayName] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @HostGroupId IS NULL
            OR EXISTS
            (
                SELECT 1
                FROM [monitoring].[HostGroupMembers] AS [HGM]
                WHERE [HGM].[HostId] = [H].[Id]
                    AND [HGM].[HostGroupId] = @HostGroupId
            )
        )
        AND
        (
            @ProxyId IS NULL
            OR [H].[ProxyId] = @ProxyId
        )
        AND
        (
            @DirectMonitoringOnly = 0
            OR [H].[ProxyId] IS NULL
        );
END;
GO