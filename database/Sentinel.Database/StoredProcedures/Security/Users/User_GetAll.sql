CREATE PROCEDURE [security].[User_GetAll]
    @Search NVARCHAR(256) = NULL,
    @IsEnabled BIT = NULL,
    @IsLockedOut BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 54007, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 54008, 'Page size must be between 1 and 500.', 1;

    DECLARE @CurrentUtc DATETIME2(7) =
        SYSUTCDATETIME();

    DECLARE @Offset BIGINT =
        (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    DECLARE @SearchPattern NVARCHAR(1024);

    IF @Search IS NOT NULL
    BEGIN
        SET @SearchPattern =
            REPLACE(
                REPLACE(
                    REPLACE(
                        REPLACE(@Search, N'\', N'\\'),
                        N'%', N'\%'
                    ),
                    N'_', N'\_'
                ),
                N'[', N'\['
            );

        SET @SearchPattern =
            N'%' + @SearchPattern + N'%';
    END;

    SELECT
        U.[Id],
        U.[Username],
        U.[Email],
        U.[DisplayName],
        U.[IsEnabled],
        U.[FailedLoginAttempts],
        U.[LockoutEndAtUtc],
        U.[LastLoginAtUtc],
        U.[CreatedAtUtc],
        U.[UpdatedAtUtc],

        CAST
        (
            CASE
                WHEN U.[LockoutEndAtUtc] > @CurrentUtc THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [IsLockedOut]

    FROM [security].[Users] AS U

    WHERE
        (
            @Search IS NULL
            OR U.[Username] LIKE @SearchPattern ESCAPE N'\'
            OR U.[Email] LIKE @SearchPattern ESCAPE N'\'
            OR U.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @IsEnabled IS NULL
            OR U.[IsEnabled] = @IsEnabled
        )
        AND
        (
            @IsLockedOut IS NULL
            OR
            (
                @IsLockedOut = 1
                AND U.[LockoutEndAtUtc] > @CurrentUtc
            )
            OR
            (
                @IsLockedOut = 0
                AND
                (
                    U.[LockoutEndAtUtc] IS NULL
                    OR U.[LockoutEndAtUtc] <= @CurrentUtc
                )
            )
        )

    ORDER BY
        U.[Username],
        U.[Id]

    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [security].[Users] AS U

    WHERE
        (
            @Search IS NULL
            OR U.[Username] LIKE @SearchPattern ESCAPE N'\'
            OR U.[Email] LIKE @SearchPattern ESCAPE N'\'
            OR U.[DisplayName] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @IsEnabled IS NULL
            OR U.[IsEnabled] = @IsEnabled
        )
        AND
        (
            @IsLockedOut IS NULL
            OR
            (
                @IsLockedOut = 1
                AND U.[LockoutEndAtUtc] > @CurrentUtc
            )
            OR
            (
                @IsLockedOut = 0
                AND
                (
                    U.[LockoutEndAtUtc] IS NULL
                    OR U.[LockoutEndAtUtc] <= @CurrentUtc
                )
            )
        );
END;
GO