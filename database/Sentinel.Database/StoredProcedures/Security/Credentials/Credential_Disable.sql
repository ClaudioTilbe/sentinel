CREATE PROCEDURE [security].[Credential_Disable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [security].[Credentials]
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
        THROW 54035, 'Credential does not exist.', 1;
END;
GO