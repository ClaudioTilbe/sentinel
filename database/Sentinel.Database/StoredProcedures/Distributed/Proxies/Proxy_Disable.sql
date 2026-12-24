CREATE PROCEDURE [distributed].[Proxy_Disable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [distributed].[Proxies]
    SET
        [Status] = 0,

        [UpdatedAtUtc] =
            CASE
                WHEN [IsEnabled] = 1 THEN SYSUTCDATETIME()
                ELSE [UpdatedAtUtc]
            END,

        [IsEnabled] = 0

    WHERE [Id] = @Id;

    IF @@ROWCOUNT = 0
        THROW 56014, 'Proxy does not exist.', 1;
END;
GO