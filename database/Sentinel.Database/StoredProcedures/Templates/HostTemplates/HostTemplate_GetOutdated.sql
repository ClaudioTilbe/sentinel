CREATE PROCEDURE [templates].[HostTemplate_GetOutdated]
    @TemplateId BIGINT = NULL,
    @HostId BIGINT = NULL,
    @BatchSize INT = 100
AS
BEGIN
    SET NOCOUNT ON;

    IF @BatchSize IS NULL
        OR @BatchSize NOT BETWEEN 1 AND 1000
        THROW 55051, 'Batch size must be between 1 and 1000.', 1;

    SELECT TOP (@BatchSize)
        HT.[HostId],
        HT.[TemplateId],
        H.[Name] AS [HostName],
        H.[DisplayName] AS [HostDisplayName],
        H.[IsEnabled] AS [HostIsEnabled],
        T.[Name] AS [TemplateName],
        T.[DisplayName] AS [TemplateDisplayName],
        HT.[AppliedVersion],
        T.[Version] AS [CurrentVersion],
        HT.[AppliedAtUtc],
        HT.[LastSyncAtUtc]

    FROM [templates].[HostTemplates] AS HT

    INNER JOIN [templates].[Templates] AS T
        ON T.[Id] = HT.[TemplateId]

    INNER JOIN [monitoring].[Hosts] AS H
        ON H.[Id] = HT.[HostId]

    WHERE
        T.[IsEnabled] = 1
        AND HT.[AppliedVersion] < T.[Version]
        AND
        (
            @TemplateId IS NULL
            OR HT.[TemplateId] = @TemplateId
        )
        AND
        (
            @HostId IS NULL
            OR HT.[HostId] = @HostId
        )

    ORDER BY
        COALESCE
        (
            HT.[LastSyncAtUtc],
            HT.[AppliedAtUtc]
        ),
        HT.[TemplateId],
        HT.[HostId];
END;
GO