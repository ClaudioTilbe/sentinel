CREATE PROCEDURE [notifications].[Alert_PurgeExpired]
    @CompletedBeforeUtc DATETIME2(7),
    @BatchSize INT = 10000
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @CompletedBeforeUtc IS NULL
        OR @CompletedBeforeUtc > SYSUTCDATETIME()
        THROW 58072, 'Invalid alert retention cutoff.', 1;

    IF @BatchSize IS NULL
        OR @BatchSize NOT BETWEEN 1 AND 100000
        THROW 58063, 'Invalid alert batch size.', 1;

    ;WITH [ExpiredAlerts] AS
    (
        SELECT TOP (@BatchSize)
            AL.*

        FROM [notifications].[Alerts] AS AL
            WITH (UPDLOCK, READPAST, READCOMMITTEDLOCK)

        WHERE
            AL.[Status] IN (2, 3, 5)
            AND AL.[CompletedAtUtc] < @CompletedBeforeUtc

        ORDER BY
            AL.[CompletedAtUtc],
            AL.[Id]
    )

    DELETE FROM [ExpiredAlerts];

    SELECT CONVERT(BIGINT, @@ROWCOUNT) AS [DeletedCount];
END;
GO