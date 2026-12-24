CREATE PROCEDURE [templates].[HostTemplate_GetByHostId]
    @HostId BIGINT,
    @IsEnabled BIT = NULL,
    @NeedsSynchronization BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        HT.[HostId],
        HT.[TemplateId],
        T.[Name],
        T.[DisplayName],
        T.[Description],
        HT.[AppliedVersion],
        T.[Version] AS [CurrentVersion],
        T.[IsEnabled],
        HT.[AppliedAtUtc],
        HT.[LastSyncAtUtc],

        CAST
        (
            CASE
                WHEN HT.[AppliedVersion] <> T.[Version]
                    THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [NeedsSynchronization]

    FROM [templates].[HostTemplates] AS HT

    INNER JOIN [templates].[Templates] AS T
        ON T.[Id] = HT.[TemplateId]

    WHERE
        HT.[HostId] = @HostId
        AND
        (
            @IsEnabled IS NULL
            OR T.[IsEnabled] = @IsEnabled
        )
        AND
        (
            @NeedsSynchronization IS NULL
            OR @NeedsSynchronization =
                CASE
                    WHEN HT.[AppliedVersion] <> T.[Version]
                        THEN 1
                    ELSE 0
                END
        )

    ORDER BY
        T.[Name],
        T.[Id];
END;
GO