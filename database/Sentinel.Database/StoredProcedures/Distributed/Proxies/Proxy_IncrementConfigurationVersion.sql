CREATE PROCEDURE [distributed].[Proxy_IncrementConfigurationVersion]
    @Id BIGINT,
    @NewVersion BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @NewVersion = NULL;

    IF XACT_STATE() <> 1
        THROW 56021, 'An active committable transaction is required.', 1;

    DECLARE @CurrentVersion BIGINT;

    SELECT
        @CurrentVersion = [ConfigurationVersion]
    FROM [distributed].[Proxies]
        WITH (UPDLOCK, HOLDLOCK)
    WHERE [Id] = @Id;

    IF @CurrentVersion IS NULL
        THROW 56014, 'Proxy does not exist.', 1;

    IF @CurrentVersion = 9223372036854775807
        THROW 56015, 'Configuration version limit reached.', 1;

    SET @NewVersion = @CurrentVersion + 1;

    UPDATE [distributed].[Proxies]
    SET
        [ConfigurationVersion] = @NewVersion,
        [UpdatedAtUtc] = SYSUTCDATETIME()
    WHERE [Id] = @Id;
END;
GO