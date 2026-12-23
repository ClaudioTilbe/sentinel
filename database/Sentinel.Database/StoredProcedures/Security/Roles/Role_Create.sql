CREATE PROCEDURE [security].[Role_Create]
    @Name NVARCHAR(128),
    @Description NVARCHAR(1024) = NULL,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL
        THROW 54016, 'Role name is required.', 1;

    IF @IsEnabled IS NULL
        THROW 54005, 'Enabled status is required.', 1;

    BEGIN TRY

        INSERT INTO [security].[Roles]
        (
            [Name],
            [Description],
            [IsSystem],
            [IsEnabled]
        )
        OUTPUT INSERTED.[Id]
        VALUES
        (
            @Name,
            @Description,
            0,
            @IsEnabled
        );

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 54017, 'Role name already exists.', 1;

        THROW;

    END CATCH;
END;
GO