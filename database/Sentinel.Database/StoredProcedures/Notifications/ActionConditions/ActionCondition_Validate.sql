CREATE PROCEDURE [notifications].[ActionCondition_Validate]
    @ConditionType INT,
    @Operator INT,
    @SeverityValue INT = NULL,
    @HostId BIGINT = NULL,
    @HostGroupId BIGINT = NULL,
    @TriggerId BIGINT = NULL,
    @TextValue NVARCHAR(512) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    ------------------------------------------------------------
    -- Validate condition type.
    ------------------------------------------------------------

    IF @ConditionType IS NULL
        OR @ConditionType NOT IN (1, 2, 3, 4, 5)
        THROW 58029, 'Invalid action condition type.', 1;

    ------------------------------------------------------------
    -- Validate operator.
    ------------------------------------------------------------

    IF @Operator IS NULL
        OR @Operator NOT IN (1, 2, 3, 4, 5, 6)
        THROW 58030, 'Invalid action condition operator.', 1;

    ------------------------------------------------------------
    -- Validate operator compatibility.
    ------------------------------------------------------------

    IF NOT
    (
        (
            @ConditionType = 1
            AND @Operator IN (1, 2, 3, 4)
        )
        OR
        (
            @ConditionType IN (2, 3, 4)
            AND @Operator IN (1, 2)
        )
        OR
        (
            @ConditionType = 5
            AND @Operator IN (1, 2, 5, 6)
        )
    )
        THROW 58031, 'Operator is incompatible with condition type.', 1;

    ------------------------------------------------------------
    -- Validate severity.
    ------------------------------------------------------------

    IF @SeverityValue IS NOT NULL
        AND @SeverityValue NOT IN (1, 2, 3, 4, 5)
        THROW 58032, 'Invalid action condition severity.', 1;

    ------------------------------------------------------------
    -- Validate condition value consistency.
    ------------------------------------------------------------

    IF NOT
    (
        (
            @ConditionType = 1
            AND @SeverityValue IS NOT NULL
            AND @HostId IS NULL
            AND @HostGroupId IS NULL
            AND @TriggerId IS NULL
            AND @TextValue IS NULL
        )
        OR
        (
            @ConditionType = 2
            AND @SeverityValue IS NULL
            AND @HostId IS NOT NULL
            AND @HostGroupId IS NULL
            AND @TriggerId IS NULL
            AND @TextValue IS NULL
        )
        OR
        (
            @ConditionType = 3
            AND @SeverityValue IS NULL
            AND @HostId IS NULL
            AND @HostGroupId IS NOT NULL
            AND @TriggerId IS NULL
            AND @TextValue IS NULL
        )
        OR
        (
            @ConditionType = 4
            AND @SeverityValue IS NULL
            AND @HostId IS NULL
            AND @HostGroupId IS NULL
            AND @TriggerId IS NOT NULL
            AND @TextValue IS NULL
        )
        OR
        (
            @ConditionType = 5
            AND @SeverityValue IS NULL
            AND @HostId IS NULL
            AND @HostGroupId IS NULL
            AND @TriggerId IS NULL
            AND @TextValue IS NOT NULL
            AND LEN(TRIM(@TextValue)) > 0
        )
    )
        THROW 58033, 'Invalid action condition value configuration.', 1;

    ------------------------------------------------------------
    -- Validate host.
    ------------------------------------------------------------

    IF @HostId IS NOT NULL
        AND NOT EXISTS
        (
            SELECT 1

            FROM [monitoring].[Hosts] WITH (HOLDLOCK)

            WHERE [Id] = @HostId
        )
        THROW 51006, 'Host does not exist.', 1;

    ------------------------------------------------------------
    -- Validate host group.
    ------------------------------------------------------------

    IF @HostGroupId IS NOT NULL
        AND NOT EXISTS
        (
            SELECT 1

            FROM [monitoring].[HostGroups] WITH (HOLDLOCK)

            WHERE [Id] = @HostGroupId
        )
        THROW 51024, 'Host group does not exist.', 1;

    ------------------------------------------------------------
    -- Validate trigger.
    ------------------------------------------------------------

    IF @TriggerId IS NOT NULL
        AND NOT EXISTS
        (
            SELECT 1

            FROM [monitoring].[Triggers] WITH (HOLDLOCK)

            WHERE [Id] = @TriggerId
        )
        THROW 51057, 'Trigger does not exist.', 1;
END;
GO