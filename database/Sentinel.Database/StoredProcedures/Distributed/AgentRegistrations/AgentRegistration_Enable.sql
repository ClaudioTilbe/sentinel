CREATE PROCEDURE [distributed].[AgentRegistration_Enable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [distributed].[AgentRegistrations]
    SET
        [Status] =
            CASE
                WHEN [IsEnabled] = 0 THEN 0
                ELSE [Status]
            END,

        [AppliedConfigurationVersion] =
            CASE
                WHEN [IsEnabled] = 0 THEN NULL
                ELSE [AppliedConfigurationVersion]
            END,

        [LastConfigurationSyncAtUtc] =
            CASE
                WHEN [IsEnabled] = 0 THEN NULL
                ELSE [LastConfigurationSyncAtUtc]
            END,

        [UpdatedAtUtc] =
            CASE
                WHEN [IsEnabled] = 0 THEN SYSUTCDATETIME()
                ELSE [UpdatedAtUtc]
            END,

        [IsEnabled] = 1

    WHERE [Id] = @Id;

    IF @@ROWCOUNT = 0
        THROW 56025, 'Agent registration does not exist.', 1;
END;
GO