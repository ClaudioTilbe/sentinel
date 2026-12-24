CREATE PROCEDURE [distributed].[AgentRegistration_Disable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [distributed].[AgentRegistrations]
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
        THROW 56025, 'Agent registration does not exist.', 1;
END;
GO