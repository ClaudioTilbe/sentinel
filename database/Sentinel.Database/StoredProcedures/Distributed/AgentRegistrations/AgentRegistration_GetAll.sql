CREATE PROCEDURE [distributed].[AgentRegistration_GetAll]
    @Search NVARCHAR(256) = NULL,
    @Status INT = NULL,
    @IsEnabled BIT = NULL,
    @ProxyId BIGINT = NULL,
    @DirectOnly BIT = 0,
    @NeedsSynchronization BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @Status IS NOT NULL
        AND @Status NOT IN (0, 1, 2, 3)
        THROW 56011, 'Invalid distributed node status.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 56012, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 56013, 'Page size must be between 1 and 500.', 1;

    IF @DirectOnly IS NULL
        THROW 56026, 'Direct communication filter is required.', 1;

    IF @DirectOnly = 1 AND @ProxyId IS NOT NULL
        THROW 56027, 'Direct communication and proxy filters cannot be combined.', 1;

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
        A.[Id],
        A.[HostId],
        A.[RegistrationId],
        A.[CredentialId],
        A.[MachineName],
        A.[OperatingSystem],
        A.[Architecture],
        A.[SoftwareVersion],
        A.[Status],
        A.[HeartbeatIntervalSeconds],
        A.[ConfigurationVersion],
        A.[AppliedConfigurationVersion],
        A.[LastSeenAtUtc],
        A.[LastConfigurationSyncAtUtc],
        A.[IsEnabled],
        A.[RegisteredAtUtc],
        A.[UpdatedAtUtc],

        H.[Name] AS [HostName],
        H.[DisplayName] AS [HostDisplayName],
        H.[IsEnabled] AS [HostIsEnabled],
        H.[ProxyId],
        P.[Name] AS [ProxyName],

        CAST
        (
            CASE
                WHEN A.[AppliedConfigurationVersion] IS NULL
                    OR A.[AppliedConfigurationVersion]
                        < A.[ConfigurationVersion]
                THEN 1
                ELSE 0
            END AS BIT
        ) AS [NeedsSynchronization]

    FROM [distributed].[AgentRegistrations] AS A

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = A.[HostId]

    LEFT JOIN [distributed].[Proxies] AS P
        ON P.[Id] = H.[ProxyId]

    WHERE
        (
            @Search IS NULL
            OR H.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR H.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
            OR A.[MachineName] LIKE @SearchPattern ESCAPE N'\'
            OR A.[OperatingSystem] LIKE @SearchPattern ESCAPE N'\'
        )
        AND (@Status IS NULL OR A.[Status] = @Status)
        AND (@IsEnabled IS NULL OR A.[IsEnabled] = @IsEnabled)
        AND (@ProxyId IS NULL OR H.[ProxyId] = @ProxyId)
        AND (@DirectOnly = 0 OR H.[ProxyId] IS NULL)
        AND
        (
            @NeedsSynchronization IS NULL
            OR @NeedsSynchronization =
                CASE
                    WHEN A.[AppliedConfigurationVersion] IS NULL
                        OR A.[AppliedConfigurationVersion]
                            < A.[ConfigurationVersion]
                    THEN 1
                    ELSE 0
                END
        )

    ORDER BY
        H.[Name],
        A.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]

    FROM [distributed].[AgentRegistrations] AS A

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = A.[HostId]

    WHERE
        (
            @Search IS NULL
            OR H.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR H.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
            OR A.[MachineName] LIKE @SearchPattern ESCAPE N'\'
            OR A.[OperatingSystem] LIKE @SearchPattern ESCAPE N'\'
        )
        AND (@Status IS NULL OR A.[Status] = @Status)
        AND (@IsEnabled IS NULL OR A.[IsEnabled] = @IsEnabled)
        AND (@ProxyId IS NULL OR H.[ProxyId] = @ProxyId)
        AND (@DirectOnly = 0 OR H.[ProxyId] IS NULL)
        AND
        (
            @NeedsSynchronization IS NULL
            OR @NeedsSynchronization =
                CASE
                    WHEN A.[AppliedConfigurationVersion] IS NULL
                        OR A.[AppliedConfigurationVersion]
                            < A.[ConfigurationVersion]
                    THEN 1
                    ELSE 0
                END
        );
END;
GO