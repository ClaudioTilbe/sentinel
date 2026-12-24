CREATE PROCEDURE [templates].[Template_IncrementVersion]
    @Id BIGINT,
    @NewVersion INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @NewVersion = NULL;

    IF @@TRANCOUNT = 0 OR XACT_STATE() <> 1
        THROW 55008, 'An active transaction is required.', 1;

    DECLARE @CurrentVersion INT;

    SELECT
        @CurrentVersion = [Version]
    FROM [templates].[Templates]
        WITH (UPDLOCK, HOLDLOCK)
    WHERE [Id] = @Id;

    IF @CurrentVersion IS NULL
        THROW 55007, 'Template does not exist.', 1;

    IF @CurrentVersion = 2147483647
        THROW 55009, 'Template version limit has been reached.', 1;

    SET @NewVersion = @CurrentVersion + 1;

    UPDATE [templates].[Templates]
    SET
        [Version] = @NewVersion,
        [UpdatedAtUtc] = SYSUTCDATETIME()
    WHERE [Id] = @Id;
END;
GO