CREATE PROCEDURE [security].[Credential_Enable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [security].[Credentials]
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
        THROW 54035, 'Credential does not exist.', 1;
END;
GO