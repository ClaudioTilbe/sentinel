CREATE PROCEDURE [notifications].[Action_GetEnabled]
    @EventType INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @EventType IS NULL
        OR @EventType NOT IN (1, 2)
        THROW 58021, 'Invalid action event type.', 1;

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
        A.[IsEnabled] = 1

        AND A.[EventType] = @EventType

        AND EXISTS
        (
            SELECT 1

            FROM [notifications].[ActionConditions] AS AC

            WHERE AC.[ActionId] = A.[Id]
        )

        AND EXISTS
        (
            SELECT 1

            FROM [notifications].[ActionOperations] AS AO

            WHERE
                AO.[ActionId] = A.[Id]
                AND AO.[IsEnabled] = 1
        )

    ORDER BY A.[Id];
END;
GO