CREATE PROCEDURE [discovery].[DiscoveryRule_Disable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [discovery].[DiscoveryRules]
    SET
        [UpdatedAtUtc] =
            CASE
                WHEN [IsEnabled] = 1
                    THEN SYSUTCDATETIME()
                ELSE [UpdatedAtUtc]
            END,

        [IsEnabled] = 0

    WHERE [Id] = @Id;

    IF @@ROWCOUNT = 0
        THROW 57011, 'Discovery rule does not exist.', 1;
END;
GO