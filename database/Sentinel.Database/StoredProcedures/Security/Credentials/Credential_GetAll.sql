CREATE PROCEDURE [security].[Credential_GetAll]
    @Search NVARCHAR(256) = NULL,
    @CredentialType INT = NULL,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @CredentialType IS NOT NULL
        AND @CredentialType NOT IN (1, 2, 3, 4, 5, 6, 7, 8)
        THROW 54030, 'Invalid credential type.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 54007, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 54008, 'Page size must be between 1 and 500.', 1;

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
        C.[Id],
        C.[Name],
        C.[Description],
        C.[CredentialType],
        C.[IsEnabled],
        C.[CreatedAtUtc],
        C.[UpdatedAtUtc]
    FROM [security].[Credentials] AS C
    WHERE
        (
            @Search IS NULL
            OR C.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR C.[Description] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @CredentialType IS NULL
            OR C.[CredentialType] = @CredentialType
        )
        AND
        (
            @IsEnabled IS NULL
            OR C.[IsEnabled] = @IsEnabled
        )
    ORDER BY
        C.[Name],
        C.[Id]
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    SELECT
        COUNT_BIG(*) AS [TotalCount]
    FROM [security].[Credentials] AS C
    WHERE
        (
            @Search IS NULL
            OR C.[Name] LIKE @SearchPattern ESCAPE N'\'
            OR C.[Description] LIKE @SearchPattern ESCAPE N'\'
        )
        AND
        (
            @CredentialType IS NULL
            OR C.[CredentialType] = @CredentialType
        )
        AND
        (
            @IsEnabled IS NULL
            OR C.[IsEnabled] = @IsEnabled
        );
END;
GO