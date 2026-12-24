CREATE PROCEDURE [templates].[Template_Update]
    @Id BIGINT,
    @Name NVARCHAR(128),
    @DisplayName NVARCHAR(256),
    @Description NVARCHAR(1024) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @DisplayName = NULLIF(TRIM(@DisplayName), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL
        THROW 55001, 'Template name is required.', 1;

    IF @DisplayName IS NULL
        THROW 55002, 'Template display name is required.', 1;

    BEGIN TRY

        UPDATE [templates].[Templates]
        SET
            [Name] = @Name,
            [DisplayName] = @DisplayName,
            [Description] = @Description,
            [UpdatedAtUtc] = SYSUTCDATETIME()
        WHERE [Id] = @Id;

        IF @@ROWCOUNT = 0
            THROW 55007, 'Template does not exist.', 1;

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 55004, 'Template name already exists.', 1;

        THROW;

    END CATCH;
END;
GO