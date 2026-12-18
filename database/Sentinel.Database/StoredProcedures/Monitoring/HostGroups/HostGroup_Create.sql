CREATE PROCEDURE [monitoring].[HostGroup_Create]
    @Name NVARCHAR(128),
    @Description NVARCHAR(1024) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = TRIM(@Name);
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL OR LEN(@Name) = 0
        THROW 51022, 'Host group name is required.', 1;

    BEGIN TRY

        INSERT INTO [monitoring].[HostGroups]
        (
            [Name],
            [Description]
        )
        OUTPUT INSERTED.[Id]
        VALUES
        (
            @Name,
            @Description
        );

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 51023, 'A host group with this name already exists.', 1;

        THROW;

    END CATCH;
END;
GO