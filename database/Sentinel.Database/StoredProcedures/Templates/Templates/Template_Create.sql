CREATE PROCEDURE [templates].[Template_Create]
    @Name NVARCHAR(128),
    @DisplayName NVARCHAR(256),
    @Description NVARCHAR(1024) = NULL,
    @IsEnabled BIT = 1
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

    IF @IsEnabled IS NULL
        THROW 55003, 'Enabled status is required.', 1;

    BEGIN TRY

        INSERT INTO [templates].[Templates]
        (
            [Name],
            [DisplayName],
            [Description],
            [IsEnabled]
        )
        OUTPUT
            INSERTED.[Id]
        VALUES
        (
            @Name,
            @DisplayName,
            @Description,
            @IsEnabled
        );

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 55004, 'Template name already exists.', 1;

        THROW;

    END CATCH;
END;
GO