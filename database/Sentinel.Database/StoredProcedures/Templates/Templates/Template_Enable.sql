CREATE PROCEDURE [templates].[Template_Enable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [templates].[Templates]
    SET
        [UpdatedAtUtc] =
            CASE
                WHEN [IsEnabled] = 0
                    THEN SYSUTCDATETIME()
                ELSE [UpdatedAtUtc]
            END,
        [IsEnabled] = 1
    WHERE [Id] = @Id;

    IF @@ROWCOUNT = 0
        THROW 55007, 'Template does not exist.', 1;
END;
GO