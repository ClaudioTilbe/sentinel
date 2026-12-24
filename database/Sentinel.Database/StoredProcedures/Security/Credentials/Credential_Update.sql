CREATE PROCEDURE [security].[Credential_Update]
    @Id BIGINT,
    @Name NVARCHAR(128),
    @Description NVARCHAR(1024) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL
        THROW 54029, 'Credential name is required.', 1;

    BEGIN TRY

        UPDATE [security].[Credentials]
        SET
            [Name] = @Name,
            [Description] = @Description,
            [UpdatedAtUtc] = SYSUTCDATETIME()
        WHERE [Id] = @Id;

        IF @@ROWCOUNT = 0
            THROW 54035, 'Credential does not exist.', 1;

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 54034, 'Credential name already exists.', 1;

        THROW;

    END CATCH;
END;
GO