CREATE PROCEDURE [notifications].[Action_GetByName]
    @Name NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');

    IF @Name IS NULL
        THROW 58020, 'Action name is required.', 1;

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

    FROM [notifications].[Actions] AS A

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

    WHERE A.[Name] = @Name;
END;
GO