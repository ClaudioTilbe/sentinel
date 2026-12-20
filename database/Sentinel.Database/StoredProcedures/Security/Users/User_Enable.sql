CREATE PROCEDURE [security].[User_Enable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [security].[Users]
    SET
        [UpdatedAtUtc] =
            CASE
                WHEN [IsEnabled] = 0 THEN SYSUTCDATETIME()
                ELSE [UpdatedAtUtc]
            END,
        [IsEnabled] = 1
    WHERE [Id] = @Id;

    IF @@ROWCOUNT = 0
        THROW 54009, 'User does not exist.', 1;
END;
GO