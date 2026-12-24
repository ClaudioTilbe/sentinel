CREATE PROCEDURE [distributed].[AgentRegistration_MarkOffline]
    @MissedHeartbeats INT = 3,
    @BatchSize INT = 1000
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @MissedHeartbeats IS NULL
        OR @MissedHeartbeats NOT BETWEEN 2 AND 10
        THROW 56019, 'Missed heartbeat threshold must be between 2 and 10.', 1;

    IF @BatchSize IS NULL
        OR @BatchSize NOT BETWEEN 1 AND 10000
        THROW 56020, 'Batch size must be between 1 and 10000.', 1;

    DECLARE @NowUtc DATETIME2(7) =
        SYSUTCDATETIME();

    ;WITH Candidates AS
    (
        SELECT TOP (@BatchSize)
            A.[Id],
            A.[Status]

        FROM [distributed].[AgentRegistrations] AS A
            WITH (UPDLOCK)

        INNER JOIN [monitoring].[Hosts] AS H
            ON H.[Id] = A.[HostId]

        LEFT JOIN [distributed].[Proxies] AS P
            ON P.[Id] = H.[ProxyId]

        WHERE
            A.[IsEnabled] = 1
            AND H.[IsEnabled] = 1
            AND A.[Status] IN (1, 3)
            AND A.[LastSeenAtUtc] IS NOT NULL

            AND
            (
                H.[ProxyId] IS NULL
                OR
                (
                    P.[IsEnabled] = 1
                    AND P.[Status] IN (1, 3)
                    AND P.[LastSeenAtUtc] IS NOT NULL

                    AND DATEDIFF_BIG
                    (
                        SECOND,
                        P.[LastSeenAtUtc],
                        @NowUtc
                    )
                    <
                    (
                        CAST(
                            P.[HeartbeatIntervalSeconds]
                            AS BIGINT
                        ) * @MissedHeartbeats
                    )
                )
            )

            AND DATEDIFF_BIG
            (
                SECOND,
                A.[LastSeenAtUtc],
                @NowUtc
            )
            >=
            (
                CAST(
                    A.[HeartbeatIntervalSeconds]
                    AS BIGINT
                ) * @MissedHeartbeats
            )

        ORDER BY
            A.[LastSeenAtUtc],
            A.[Id]
    )
    UPDATE Candidates
    SET [Status] = 2

    OUTPUT
        INSERTED.[Id] AS [AgentRegistrationId],
        DELETED.[Status] AS [PreviousStatus],
        INSERTED.[Status] AS [CurrentStatus],
        @NowUtc AS [DetectedAtUtc];
END;
GO