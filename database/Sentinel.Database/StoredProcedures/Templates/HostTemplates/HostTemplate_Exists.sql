CREATE PROCEDURE [templates].[HostTemplate_Exists]
    @HostId BIGINT,
    @TemplateId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        CAST
        (
            CASE
                WHEN EXISTS
                (
                    SELECT 1
                    FROM [templates].[HostTemplates]
                    WHERE
                        [HostId] = @HostId
                        AND [TemplateId] = @TemplateId
                )
                THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [Exists];
END;
GO