CREATE PROCEDURE [notifications].[Action_GetAll]
    @Search NVARCHAR(256) = NULL,
    @EventType INT = NULL,
    @EvaluationMode INT = NULL,
    @IsEnabled BIT = NULL,
    @PageNumber INT = 1,
    @PageSize INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    SET @Search = NULLIF(TRIM(@Search), N'');

    IF @EventType IS NOT NULL
        AND @EventType NOT IN (1, 2)
        THROW 58021, 'Invalid action event type.', 1;

    IF @EvaluationMode IS NOT NULL
        AND @EvaluationMode NOT IN (1, 2)
        THROW 58022, 'Invalid action evaluation mode.', 1;

    IF @PageNumber IS NULL OR @PageNumber < 1
        THROW 58010, 'Invalid page number.', 1;

    IF @PageSize IS NULL
        OR @PageSize NOT BETWEEN 1 AND 500
        THROW 58011, 'Page size must be between 1 and 500.', 1;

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

    ;WITH PagedActions AS
    (
        SELECT
            A.[Id],
            A.[Name],
            A.[Description],
            A.[EventType],
            A.[EvaluationMode],
            A.[IsEnabled],
            A.[CreatedAtUtc],
            A.[UpdatedAtUtc]

        FROM [notifications].[Actions] AS A

        WHERE
            (
                @EventType IS NULL
                OR A.[EventType] = @EventType
            )

            AND
            (
                @EvaluationMode IS NULL
                OR A.[EvaluationMode] = @EvaluationMode
            )

            AND
            (
                @IsEnabled IS NULL
                OR A.[IsEnabled] = @IsEnabled
            )

            AND
            (
                @Search IS NULL

                OR A.[Name]
                    LIKE @SearchPattern ESCAPE N'\'

                OR A.[Description]
                    LIKE @SearchPattern ESCAPE N'\'
            )

        ORDER BY A.[Name], A.[Id]

        OFFSET @Offset ROWS
        FETCH NEXT @PageSize ROWS ONLY
    )

    SELECT
        A.[Id],
        A.[Name],
        A.[Description],
        A.[EventType],
        A.[EvaluationMode],
        A.[IsEnabled],
        A.[CreatedAtUtc],
        A.[UpdatedAtUtc],

        C.[ConditionCount],
        O.[OperationCount],
        O.[EnabledOperationCount],

        CAST(
            CASE
                WHEN C.[ConditionCount] > 0
                    AND O.[EnabledOperationCount] > 0
                THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [IsConfigured]

    FROM PagedActions AS A

    CROSS APPLY
    (
        SELECT
            COUNT_BIG(*) AS [ConditionCount]

        FROM [notifications].[ActionConditions] AS AC

        WHERE AC.[ActionId] = A.[Id]
    ) AS C

    CROSS APPLY
    (
        SELECT
            COUNT_BIG(*) AS [OperationCount],

            COUNT_BIG(
                CASE
                    WHEN AO.[IsEnabled] = 1
                    THEN 1
                END
            ) AS [EnabledOperationCount]

        FROM [notifications].[ActionOperations] AS AO

        WHERE AO.[ActionId] = A.[Id]
    ) AS O

    ORDER BY A.[Name], A.[Id];

    ------------------------------------------------------------
    -- Total matching records.
    ------------------------------------------------------------

    SELECT COUNT_BIG(*) AS [TotalCount]

    FROM [notifications].[Actions] AS A

    WHERE
        (
            @EventType IS NULL
            OR A.[EventType] = @EventType
        )

        AND
        (
            @EvaluationMode IS NULL
            OR A.[EvaluationMode] = @EvaluationMode
        )

        AND
        (
            @IsEnabled IS NULL
            OR A.[IsEnabled] = @IsEnabled
        )

        AND
        (
            @Search IS NULL

            OR A.[Name]
                LIKE @SearchPattern ESCAPE N'\'

            OR A.[Description]
                LIKE @SearchPattern ESCAPE N'\'
        );
END;
GO