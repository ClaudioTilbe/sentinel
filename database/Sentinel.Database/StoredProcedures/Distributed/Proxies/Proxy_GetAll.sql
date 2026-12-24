CREATE PROCEDURE [distributed].[Proxy_GetAll]
    @Search NVARCHAR(256) = NULL,
    @Mode INT = NULL,
    @Status INT = NULL,
    @IsEnabled BIT = NULL,
    @NeedsSynchronization BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @Mode IS NOT NULL
        AND @Mode NOT IN (1, 2)
        THROW 56003, 'Invalid proxy mode.', 1;

    IF @Status IS NOT NULL
        AND @Status NOT IN (0, 1, 2, 3)
        THROW 56011, 'Invalid distributed node status.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 56012, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 56013, 'Page size must be between 1 and 500.', 1;

    DECLARE @Offset BIGINT =
        (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    DECLARE @SearchPattern NVARCHAR(1024);

    IF @Search IS NOT NULL
    BEGIN
        SET @SearchPattern =
            N'%' +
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

    SELECT
        P.[Id],
        P.[RegistrationId],
        P.[CredentialId],
        P.[Name],
        P.[DisplayName],
        P.[Description],
        P.[Address],
        P.[Port],
        P.[Mode],
        P.[SoftwareVersion],
        P.[Status],
        P.[HeartbeatIntervalSeconds],
        P.[ConfigurationVersion],
        P.[AppliedConfigurationVersion],
        P.[LastSeenAtUtc],
        P.[LastConfigurationSyncAtUtc],
        P.[IsEnabled],
        P.[CreatedAtUtc],
        P.[UpdatedAtUtc],

        CAST
        (
            CASE
                WHEN P.[AppliedConfigurationVersion] IS NULL
                    OR P.[AppliedConfigurationVersion]
                        < P.[ConfigurationVersion]
                THEN 1
                ELSE 0
            END AS BIT
        ) AS [NeedsSynchronization],

        HC.[HostCount]

    FROM [distributed].[Proxies] AS P

    CROSS APPLY
    (
        SELECT COUNT_BIG(*) AS [HostCount]
        FROM [monitoring].[Hosts] AS H
        WHERE H.[ProxyId] = P.[Id]
    ) AS HC

    WHERE
        (
            @Search IS NULL
            OR P.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR P.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
            OR P.[Address] LIKE @SearchPattern ESCAPE N'\'
        )
        AND (@Mode IS NULL OR P.[Mode] = @Mode)
        AND (@Status IS NULL OR P.[Status] = @Status)
        AND (@IsEnabled IS NULL OR P.[IsEnabled] = @IsEnabled)
        AND
        (
            @NeedsSynchronization IS NULL
            OR @NeedsSynchronization =
                CASE
                    WHEN P.[AppliedConfigurationVersion] IS NULL
                        OR P.[AppliedConfigurationVersion]
                            < P.[ConfigurationVersion]
                    THEN 1
                    ELSE 0
                END
        )

    ORDER BY
        P.[Name],
        P.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]

    FROM [distributed].[Proxies] AS P

    WHERE
        (
            @Search IS NULL
            OR P.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR P.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
            OR P.[Address] LIKE @SearchPattern ESCAPE N'\'
        )
        AND (@Mode IS NULL OR P.[Mode] = @Mode)
        AND (@Status IS NULL OR P.[Status] = @Status)
        AND (@IsEnabled IS NULL OR P.[IsEnabled] = @IsEnabled)
        AND
        (
            @NeedsSynchronization IS NULL
            OR @NeedsSynchronization =
                CASE
                    WHEN P.[AppliedConfigurationVersion] IS NULL
                        OR P.[AppliedConfigurationVersion]
                            < P.[ConfigurationVersion]
                    THEN 1
                    ELSE 0
                END
        );
END;
GO