CREATE PROCEDURE [topology].[NetworkInterface_GetAll]
    @Search NVARCHAR(256) = NULL,
    @HostId BIGINT = NULL,
    @InterfaceType INT = NULL,
    @AdministrativeStatus INT = NULL,
    @OperationalStatus INT = NULL,
    @IsDiscovered BIT = NULL,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 59008, 'Invalid network map page number.', 1;

    IF @PageSize IS NULL OR @PageSize NOT BETWEEN 1 AND 500
        THROW 59009, 'Invalid network map page size.', 1;

    IF @InterfaceType IS NOT NULL
        AND @InterfaceType NOT BETWEEN 0 AND 7
        THROW 59021, 'Invalid network interface type.', 1;

    IF @OperationalStatus IS NOT NULL
        AND @OperationalStatus NOT BETWEEN 0 AND 7
        THROW 59030, 'Invalid network interface operational status.', 1;

    IF @AdministrativeStatus IS NOT NULL
        AND @AdministrativeStatus NOT BETWEEN 0 AND 3
        THROW 59031, 'Invalid network interface administrative status.', 1;

    DECLARE @Offset BIGINT =
        (CONVERT(BIGINT, @PageNumber) - 1) * @PageSize;

    DECLARE @SearchPattern NVARCHAR(1024);

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @Search IS NOT NULL
    BEGIN

        SET @SearchPattern =
            N'%' +
            REPLACE
            (
                REPLACE
                (
                    REPLACE
                    (
                        REPLACE(@Search, N'~', N'~~'),
                        N'%', N'~%'
                    ),
                    N'_', N'~_'
                ),
                N'[', N'~['
            )
            + N'%';

    END;

    ------------------------------------------------------------
    -- Paginated results.
    ------------------------------------------------------------

    SELECT
        NI.[Id],
        NI.[HostId],
        NI.[InterfaceIndex],
        NI.[Name],
        NI.[Alias],
        NI.[Description],
        NI.[InterfaceType],
        NI.[MacAddress],
        NI.[Mtu],
        NI.[SpeedBps],
        NI.[AdministrativeStatus],
        NI.[OperationalStatus],
        NI.[IsDiscovered],
        NI.[IsEnabled],
        NI.[LastSeenAtUtc],
        NI.[LastStatusChangeAtUtc],
        NI.[CreatedAtUtc],
        NI.[UpdatedAtUtc],

        H.[Name] AS [HostName],
        H.[DisplayName] AS [HostDisplayName],
        H.[IsEnabled] AS [HostIsEnabled]

    FROM [topology].[NetworkInterfaces] AS NI

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = NI.[HostId]

    WHERE
        (
            @SearchPattern IS NULL
            OR NI.[Name] LIKE @SearchPattern ESCAPE N'~'
            OR NI.[Alias] LIKE @SearchPattern ESCAPE N'~'
            OR NI.[Description] LIKE @SearchPattern ESCAPE N'~'
            OR NI.[MacAddress] LIKE @SearchPattern ESCAPE N'~'
            OR H.[Name] LIKE @SearchPattern ESCAPE N'~'
            OR H.[DisplayName] LIKE @SearchPattern ESCAPE N'~'
        )

        AND (@HostId IS NULL OR NI.[HostId] = @HostId)

        AND
        (
            @InterfaceType IS NULL
            OR NI.[InterfaceType] = @InterfaceType
        )

        AND
        (
            @AdministrativeStatus IS NULL
            OR NI.[AdministrativeStatus] = @AdministrativeStatus
        )

        AND
        (
            @OperationalStatus IS NULL
            OR NI.[OperationalStatus] = @OperationalStatus
        )

        AND
        (
            @IsDiscovered IS NULL
            OR NI.[IsDiscovered] = @IsDiscovered
        )

        AND
        (
            @IsEnabled IS NULL
            OR NI.[IsEnabled] = @IsEnabled
        )

    ORDER BY
        H.[Name],
        NI.[Name],
        NI.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    ------------------------------------------------------------
    -- Total matching records.
    ------------------------------------------------------------

    SELECT COUNT_BIG(*) AS [TotalCount]

    FROM [topology].[NetworkInterfaces] AS NI

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = NI.[HostId]

    WHERE
        (
            @SearchPattern IS NULL
            OR NI.[Name] LIKE @SearchPattern ESCAPE N'~'
            OR NI.[Alias] LIKE @SearchPattern ESCAPE N'~'
            OR NI.[Description] LIKE @SearchPattern ESCAPE N'~'
            OR NI.[MacAddress] LIKE @SearchPattern ESCAPE N'~'
            OR H.[Name] LIKE @SearchPattern ESCAPE N'~'
            OR H.[DisplayName] LIKE @SearchPattern ESCAPE N'~'
        )

        AND (@HostId IS NULL OR NI.[HostId] = @HostId)

        AND
        (
            @InterfaceType IS NULL
            OR NI.[InterfaceType] = @InterfaceType
        )

        AND
        (
            @AdministrativeStatus IS NULL
            OR NI.[AdministrativeStatus] = @AdministrativeStatus
        )

        AND
        (
            @OperationalStatus IS NULL
            OR NI.[OperationalStatus] = @OperationalStatus
        )

        AND
        (
            @IsDiscovered IS NULL
            OR NI.[IsDiscovered] = @IsDiscovered
        )

        AND
        (
            @IsEnabled IS NULL
            OR NI.[IsEnabled] = @IsEnabled
        );
END;
GO