# Captured operation catalog

This index covers all relevant operations in the preserved captures. Schemas describe observed JSON shapes, not server guarantees. Examples retain every captured sample with its flow ID, timestamp, and capture viewer. Query parameters are represented as arrays of strings, preserving repeated keys.

| Operation | Route | Samples | HTTP status | Auth roles |
|---|---|---:|---|---|
| [rest-get-v2-client-client-clientUuid](#rest-get-v2-client-client-clientuuid) | `GET /v2/client/client/{clientUuid}` | 28 | 200 | member |
| [rest-get-v2-client-client-clientUuid-features](#rest-get-v2-client-client-clientuuid-features) | `GET /v2/client/client/{clientUuid}/features` | 28 | 200 | member |
| [rest-get-v2-client-client-clientUuid-setting](#rest-get-v2-client-client-clientuuid-setting) | `GET /v2/client/client/{clientUuid}/setting` | 84 | 200 | member |
| [rest-get-v2-auth-verify-token](#rest-get-v2-auth-verify-token) | `GET /v2/auth/verify/{token}` | 10 | 200 | none |
| [rest-get-v2-user-me](#rest-get-v2-user-me) | `GET /v2/user/me` | 5 | 200 | member |
| [rest-post-v2-social-feed-user](#rest-post-v2-social-feed-user) | `POST /v2/social-feed/user` | 5 | 201 | member |
| [rest-get-v2-subscription-subscription-cancel-requests](#rest-get-v2-subscription-subscription-cancel-requests) | `GET /v2/subscription/subscription-cancel-requests` | 5 | 200 | member |
| [rest-get-v2-social-feed-feedActivity](#rest-get-v2-social-feed-feedactivity) | `GET /v2/social-feed/feedActivity` | 57 | 200 | member |
| [rest-get-v2-calendar-items-range](#rest-get-v2-calendar-items-range) | `GET /v2/calendar/items/range` | 25 | 200 | member, public |
| [graphql-GetUpcomingReservations](#graphql-getupcomingreservations) | `POST /v2/graph/graphql` | 10 | 200 | member |
| [graphql-GetPreorders](#graphql-getpreorders) | `POST /v2/graph/graphql` | 21 | 200 | member |
| [graphql-GetAttendanceStats](#graphql-getattendancestats) | `POST /v2/graph/graphql` | 10 | 200 | member |
| [graphql-GetUserSubscriptions](#graphql-getusersubscriptions) | `POST /v2/graph/graphql` | 3 | 200 | member |
| [graphql-GetClassFilters](#graphql-getclassfilters) | `POST /v2/graph/graphql` | 17 | 200 | member |
| [graphql-AppointmentHistory](#graphql-appointmenthistory) | `POST /v2/graph/graphql` | 8 | 200 | member |
| [graphql-GetClass](#graphql-getclass) | `POST /v2/graph/graphql` | 3 | 200 | member |
| [graphql-GetDocuments](#graphql-getdocuments) | `POST /v2/graph/graphql` | 1 | 200 | member |
| [graphql-CreateReservation](#graphql-createreservation) | `POST /v2/graph/graphql` | 2 | 200 | member |
| [web-get-landing-plans](#web-get-landing-plans) | `GET /landing/plans` | 4 | 200 | none |
| [web-get-landing-api-public-config](#web-get-landing-api-public-config) | `GET /landing/api/public-config` | 5 | 200 | none |
| [graphql-GetLoggedInProfile](#graphql-getloggedinprofile) | `POST /v2/graph/graphql` | 2 | 200 | member |
| [graphql-GetUserHasPassword](#graphql-getuserhaspassword) | `POST /v2/graph/graphql` | 3 | 200 | member |
| [rest-post-v2-billing-billing-secret](#rest-post-v2-billing-billing-secret) | `POST /v2/billing/billing/secret` | 3 | 200 | member |
| [web-get-landing-plans-planUuid](#web-get-landing-plans-planuuid) | `GET /landing/plans/{planUuid}` | 2 | 200, 307 | none |
| [rest-post-v2-billing-invoice-preview](#rest-post-v2-billing-invoice-preview) | `POST /v2/billing/invoice/preview` | 3 | 200 | member, public |
| [rest-get-v2-user-user-profile-status](#rest-get-v2-user-user-profile-status) | `GET /v2/user/user/profile-status` | 1 | 200 | public |
| [graphql-Login](#graphql-login) | `POST /v2/graph/graphql` | 1 | 200 | public |
| [graphql-GetLoggedInProfileLogin](#graphql-getloggedinprofilelogin) | `POST /v2/graph/graphql` | 1 | 200 | member |
| [rest-get-v2-user-profiles](#rest-get-v2-user-profiles) | `GET /v2/user/profiles` | 2 | 200 | member |
| [rest-get-v2-billing-billing](#rest-get-v2-billing-billing) | `GET /v2/billing/billing` | 1 | 200 | member |
| [rest-post-v2-subscription-clientUuid-subscription-purchase](#rest-post-v2-subscription-clientuuid-subscription-purchase) | `POST /v2/subscription/{clientUuid}/subscription/purchase` | 2 | 200 | member |
| [rest-get-v2-document-user-documents](#rest-get-v2-document-user-documents) | `GET /v2/document/user-documents` | 1 | 200 | member |
| [train-get-organization-configurations-v3](#train-get-organization-configurations-v3) | `GET /organization/configurations/v3` | 2 | 200 | member |
| [train-get-workout-classType-date-v1](#train-get-workout-classtype-date-v1) | `GET /workout/classType/date/v1` | 1 | 200 | member |
| [train-get-workout-workoutOfDay-v4](#train-get-workout-workoutofday-v4) | `GET /workout/workoutOfDay/v4` | 1 | 200 | member |

## rest-get-v2-client-client-clientUuid

Host: `api.pushpress.com`. Route: `GET /v2/client/client/{clientUuid}`.

Observed query parameters: none.

[Request schema](schemas/rest-get-v2-client-client-clientUuid.request.schema.json) · [Response schema](schemas/rest-get-v2-client-client-clientUuid.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-client-client-clientUuid.json)


## rest-get-v2-client-client-clientUuid-features

Host: `api.pushpress.com`. Route: `GET /v2/client/client/{clientUuid}/features`.

Observed query parameters: none.

[Request schema](schemas/rest-get-v2-client-client-clientUuid-features.request.schema.json) · [Response schema](schemas/rest-get-v2-client-client-clientUuid-features.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-client-client-clientUuid-features.json)


## rest-get-v2-client-client-clientUuid-setting

Host: `api.pushpress.com`. Route: `GET /v2/client/client/{clientUuid}/setting`.

Observed query parameters: `name`, `type`.

[Request schema](schemas/rest-get-v2-client-client-clientUuid-setting.request.schema.json) · [Response schema](schemas/rest-get-v2-client-client-clientUuid-setting.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-client-client-clientUuid-setting.json)


## rest-get-v2-auth-verify-token

Host: `api.pushpress.com`. Route: `GET /v2/auth/verify/{token}`.

Observed query parameters: none.

[Request schema](schemas/rest-get-v2-auth-verify-token.request.schema.json) · [Response schema](schemas/rest-get-v2-auth-verify-token.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-auth-verify-token.json)


## rest-get-v2-user-me

Host: `api.pushpress.com`. Route: `GET /v2/user/me`.

Observed query parameters: `include`.

[Request schema](schemas/rest-get-v2-user-me.request.schema.json) · [Response schema](schemas/rest-get-v2-user-me.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-user-me.json)


## rest-post-v2-social-feed-user

Host: `api.pushpress.com`. Route: `POST /v2/social-feed/user`.

Observed query parameters: none.

[Request schema](schemas/rest-post-v2-social-feed-user.request.schema.json) · [Response schema](schemas/rest-post-v2-social-feed-user.response.schema.json) · [All redacted exchanges](examples/rest-post-v2-social-feed-user.json)


## rest-get-v2-subscription-subscription-cancel-requests

Host: `api.pushpress.com`. Route: `GET /v2/subscription/subscription-cancel-requests`.

Observed query parameters: `userUuid`.

[Request schema](schemas/rest-get-v2-subscription-subscription-cancel-requests.request.schema.json) · [Response schema](schemas/rest-get-v2-subscription-subscription-cancel-requests.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-subscription-subscription-cancel-requests.json)


## rest-get-v2-social-feed-feedActivity

Host: `api.pushpress.com`. Route: `GET /v2/social-feed/feedActivity`.

Observed query parameters: `gymId`, `limit`, `offset`.

[Request schema](schemas/rest-get-v2-social-feed-feedActivity.request.schema.json) · [Response schema](schemas/rest-get-v2-social-feed-feedActivity.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-social-feed-feedActivity.json)


## rest-get-v2-calendar-items-range

Host: `api.pushpress.com`. Route: `GET /v2/calendar/items/range`.

Observed query parameters: `date`, `end`, `expand`, `limit`, `page`, `start`, `type`.

[Request schema](schemas/rest-get-v2-calendar-items-range.request.schema.json) · [Response schema](schemas/rest-get-v2-calendar-items-range.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-calendar-items-range.json)


## graphql-GetUpcomingReservations

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-GetUpcomingReservations.request.schema.json) · [Response schema](schemas/graphql-GetUpcomingReservations.response.schema.json) · [All redacted exchanges](examples/graphql-GetUpcomingReservations.json)

[Captured GraphQL document](graphql/GetUpcomingReservations.graphql)

```graphql
query GetUpcomingReservations {
  reservations: getUpcomingReservations {
    id
    uuid
    reservationTitle
    calendarItemId
    calendarItemUuid
    isActive
    isCancelled
    user
    subscription
    clientUuid
    userId
    clientId
    lateCancel
    waitlisted
    waitlistUntilTimestamp
    registrationTimestamp
    orderId
    clientUserUuid
    rawStartTime: reservationStart
    rawEndTime: reservationEnd
    rawStatus: status
    calendarItem {
      calendarItemType {
        name
        __typename
      }
      location {
        name
        link
        __typename
      }
      mainCoach {
        firstName
        lastName
        primaryImage
        __typename
      }
      assistantCoach {
        firstName
        lastName
        primaryImage
        __typename
      }
      __typename
    }
    __typename
  }
  __typename
}
```


## graphql-GetPreorders

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-GetPreorders.request.schema.json) · [Response schema](schemas/graphql-GetPreorders.response.schema.json) · [All redacted exchanges](examples/graphql-GetPreorders.json)

[Captured GraphQL document](graphql/GetPreorders.graphql)

```graphql
query GetPreorders($userUuid: String) {
  preorders: getPreorders(getPreordersInput: {userUuid: $userUuid}) {
    uuid
    name
    startTimestamp
    endTimestamp
    productImage
    purchased
    __typename
  }
  __typename
}
```


## graphql-GetAttendanceStats

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-GetAttendanceStats.request.schema.json) · [Response schema](schemas/graphql-GetAttendanceStats.response.schema.json) · [All redacted exchanges](examples/graphql-GetAttendanceStats.json)

[Captured GraphQL document](graphql/GetAttendanceStats.graphql)

```graphql
query GetAttendanceStats($userUuid: String!, $clientUuid: String!) {
  getAttendanceStats(getAttendanceStatsInput: {clientUuid: $clientUuid, userUuid: $userUuid}) {
    week
    month
    year
    allTime
    __typename
  }
  __typename
}
```


## graphql-GetUserSubscriptions

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-GetUserSubscriptions.request.schema.json) · [Response schema](schemas/graphql-GetUserSubscriptions.response.schema.json) · [All redacted exchanges](examples/graphql-GetUserSubscriptions.json)

[Captured GraphQL document](graphql/GetUserSubscriptions.graphql)

```graphql
query GetUserSubscriptions($userUuid: ID!) {
  paginatedResponse: getUserSubscriptions(getUserSubscriptionsInput: {userUuid: $userUuid}) {
    subscriptions: userSubscriptions {
      active
      amount
      chargeInterval
      currentPeriodUsage {
        available
        checkins
        lateCancels
        limit
        noShows
        period
        periodEnd
        periodStart
        reservations
        waitlists
        __typename
      }
      discount {
        active
        amount
        category
        discountType {
          discountType
          __typename
        }
        duration
        isCalendarDiscount
        isPlanDiscount
        isProductDiscount
        name
        overCost
        __typename
      }
      endDate
      intervalType
      isCheckinWindowTiedToBillingWindow
      lastCharge
      nextCharge
      paidUntil
      pauseDate
      plan {
        active
        activeSubscriptionsCount
        additionalInfo
        allowCheckins
        allowOpenGymCheckins
        amount
        calendarItemTypes
        category {
          active
          name
          __typename
        }
        confirmationMessage
        createTimestamp
        description
        entitlements {
          creditExpiry
          entitlementType
          entitlementUuid
          interval
          quantity
          refEntitlement {
            ... on AppointmentType {
              name
              uuid
              __typename
            }
            __typename
          }
          __typename
        }
        expiration
        expirationType
        hasCalendarItemTypeRestriction
        hasEntitlements
        interval
        intervalType
        isCheckinWindowTiedToBillingWindow
        isMembership
        isPublic
        isTrial
        landingPageRedirectTo
        limitCheckins
        limitCheckinsType
        limitQuantity
        name
        numberSessions
        occurrences
        planCategoryId
        planTypeId
        quantityAvailable
        recurring
        redirectBookingTo
        redirectUrl
        sessionsPerPeriod
        sessionsPeriod
        setupFee
        showInKioskMode
        tax {
          name
          rate
          __typename
        }
        type
        uuid
        __typename
      }
      resumeDate
      startDate
      status
      totalOccurrences
      uuid
      __typename
    }
    __typename
  }
  __typename
}
```


## graphql-GetClassFilters

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-GetClassFilters.request.schema.json) · [Response schema](schemas/graphql-GetClassFilters.response.schema.json) · [All redacted exchanges](examples/graphql-GetClassFilters.json)

[Captured GraphQL document](graphql/GetClassFilters.graphql)

```graphql
query GetClassFilters {
  filters: getClassFilters {
    types {
      name: type_name
      __typename
    }
    locations {
      name
      __typename
    }
    __typename
  }
  __typename
}
```


## graphql-AppointmentHistory

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-AppointmentHistory.request.schema.json) · [Response schema](schemas/graphql-AppointmentHistory.response.schema.json) · [All redacted exchanges](examples/graphql-AppointmentHistory.json)

[Captured GraphQL document](graphql/AppointmentHistory.graphql)

```graphql
query AppointmentHistory($userUuid: String!) {
  history: getUserAppointmentHistory(getUserAppointmentHistoryInput: {userUuid: $userUuid}) {
    uuid
    rawStartTime: startTime
    rawEndTime: endTime
    eventStatus
    staff {
      ...AppointmentTypeStaffFragment
      __typename
    }
    type: appointmentType {
      ...AppointmentTypeFragment
      __typename
    }
    __typename
  }
  __typename
}

fragment AppointmentTypeStaffFragment on User {
  uuid
  firstName
  lastName
  primaryImage
  __typename
}

fragment AppointmentTypeFragment on AppointmentType {
  uuid
  name
  duration
  lateCancel
  availability {
    dayOfTheWeek
    __typename
  }
  __typename
}
```


## graphql-GetClass

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-GetClass.request.schema.json) · [Response schema](schemas/graphql-GetClass.response.schema.json) · [All redacted exchanges](examples/graphql-GetClass.json)

[Captured GraphQL document](graphql/GetClass.graphql)

```graphql
query GetClass($classId: String!) {
  getClass: getCalendarItem(getCalendarItemInput: {uuid: $classId}) {
    uuid
    title
    price
    description
    attendanceCap
    spotsAvailable
    isAllDay
    registrationStartOffsetInMins: registrationStartOffset
    registrationEndOffsetInMins: registrationEndOffset
    registrationLateCancelOffset
    rawStartTime: startDatetime
    rawEndTime: endDatetime
    location {
      name
      link
      __typename
    }
    mainCoach {
      ...CoachProfile
      __typename
    }
    assistantCoach {
      ...CoachProfile
      __typename
    }
    registrations: attendees {
      name: customerName
      image: primaryImage
      registrationTimestamp
      waitlistPriority
      uuid
      status
      userUuid
      __typename
    }
    type: calendarItemType {
      uuid
      name
      __typename
    }
    __typename
  }
  __typename
}

fragment CoachProfile on Profile {
  userUuid
  firstName
  lastName
  gender
  primaryImage
  __typename
}
```


## graphql-GetDocuments

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-GetDocuments.request.schema.json) · [Response schema](schemas/graphql-GetDocuments.response.schema.json) · [All redacted exchanges](examples/graphql-GetDocuments.json)

[Captured GraphQL document](graphql/GetDocuments.graphql)

```graphql
query GetDocuments($userUuid: String!) {
  documents: getDocuments(getDocumentsInput: {userUuid: $userUuid}) {
    uuid
    title
    signed
    createdAt
    __typename
  }
  __typename
}
```


## graphql-CreateReservation

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-CreateReservation.request.schema.json) · [Response schema](schemas/graphql-CreateReservation.response.schema.json) · [All redacted exchanges](examples/graphql-CreateReservation.json)

[Captured GraphQL document](graphql/CreateReservation.graphql)

```graphql
mutation CreateReservation($clientUserUuid: String!, $calendarItemUuid: String!, $subscriptionUuid: String!, $source: String) {
  createReservation(createReservationInput: {clientUserUuid: $clientUserUuid, calendarItemUuid: $calendarItemUuid, subscriptionUuid: $subscriptionUuid, source: $source}) {
    uuid
    __typename
  }
  __typename
}
```


## web-get-landing-plans

Host: `strongfriends.pushpress.com`. Route: `GET /landing/plans`.

Observed query parameters: `JWT`, `userUuid`.

[Request schema](schemas/web-get-landing-plans.request.schema.json) · [Response schema](schemas/web-get-landing-plans.response.schema.json) · [All redacted exchanges](examples/web-get-landing-plans.json)


## web-get-landing-api-public-config

Host: `strongfriends.pushpress.com`. Route: `GET /landing/api/public-config`.

Observed query parameters: none.

[Request schema](schemas/web-get-landing-api-public-config.request.schema.json) · [Response schema](schemas/web-get-landing-api-public-config.response.schema.json) · [All redacted exchanges](examples/web-get-landing-api-public-config.json)


## graphql-GetLoggedInProfile

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-GetLoggedInProfile.request.schema.json) · [Response schema](schemas/graphql-GetLoggedInProfile.response.schema.json) · [All redacted exchanges](examples/graphql-GetLoggedInProfile.json)

[Captured GraphQL document](graphql/GetLoggedInProfile.graphql)

```graphql
query GetLoggedInProfile {
  getLoggedInProfile {
    ...ProfileFields
    __typename
  }
}

fragment ProfileFields on Profile {
  userUuid
  clientUserUuid
  firstName
  lastName
  birthday
  parentUserId
  email
  isLead
  isMember
  __typename
}
```


## graphql-GetUserHasPassword

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-GetUserHasPassword.request.schema.json) · [Response schema](schemas/graphql-GetUserHasPassword.response.schema.json) · [All redacted exchanges](examples/graphql-GetUserHasPassword.json)

[Captured GraphQL document](graphql/GetUserHasPassword.graphql)

```graphql
query GetUserHasPassword {
  getLoggedInProfile {
    hasPassword
    __typename
  }
}
```


## rest-post-v2-billing-billing-secret

Host: `api.pushpress.com`. Route: `POST /v2/billing/billing/secret`.

Observed query parameters: none.

[Request schema](schemas/rest-post-v2-billing-billing-secret.request.schema.json) · [Response schema](schemas/rest-post-v2-billing-billing-secret.response.schema.json) · [All redacted exchanges](examples/rest-post-v2-billing-billing-secret.json)


## web-get-landing-plans-planUuid

Host: `strongfriends.pushpress.com`. Route: `GET /landing/plans/{planUuid}`.

Observed query parameters: none.

[Request schema](schemas/web-get-landing-plans-planUuid.request.schema.json) · [Response schema](schemas/web-get-landing-plans-planUuid.response.schema.json) · [All redacted exchanges](examples/web-get-landing-plans-planUuid.json)


## rest-post-v2-billing-invoice-preview

Host: `api.pushpress.com`. Route: `POST /v2/billing/invoice/preview`.

Observed query parameters: none.

[Request schema](schemas/rest-post-v2-billing-invoice-preview.request.schema.json) · [Response schema](schemas/rest-post-v2-billing-invoice-preview.response.schema.json) · [All redacted exchanges](examples/rest-post-v2-billing-invoice-preview.json)


## rest-get-v2-user-user-profile-status

Host: `api.pushpress.com`. Route: `GET /v2/user/user/profile-status`.

Observed query parameters: `clientUuid`, `email`.

[Request schema](schemas/rest-get-v2-user-user-profile-status.request.schema.json) · [Response schema](schemas/rest-get-v2-user-user-profile-status.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-user-user-profile-status.json)


## graphql-Login

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-Login.request.schema.json) · [Response schema](schemas/graphql-Login.response.schema.json) · [All redacted exchanges](examples/graphql-Login.json)

[Captured GraphQL document](graphql/Login.graphql)

```graphql
mutation Login($input: LoginInput!) {
  login(loginInput: $input) {
    accessToken
    refreshToken
    clientUserUuid
    __typename
  }
}
```


## graphql-GetLoggedInProfileLogin

Host: `api.pushpress.com`. Route: `POST /v2/graph/graphql`.

Observed query parameters: none.

[Request schema](schemas/graphql-GetLoggedInProfileLogin.request.schema.json) · [Response schema](schemas/graphql-GetLoggedInProfileLogin.response.schema.json) · [All redacted exchanges](examples/graphql-GetLoggedInProfileLogin.json)

[Captured GraphQL document](graphql/GetLoggedInProfileLogin.graphql)

```graphql
query GetLoggedInProfileLogin {
  getLoggedInProfile {
    userUuid
    __typename
  }
}
```


## rest-get-v2-user-profiles

Host: `api.pushpress.com`. Route: `GET /v2/user/profiles`.

Observed query parameters: `linkedAccounts`, `user_uuid`.

[Request schema](schemas/rest-get-v2-user-profiles.request.schema.json) · [Response schema](schemas/rest-get-v2-user-profiles.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-user-profiles.json)


## rest-get-v2-billing-billing

Host: `api.pushpress.com`. Route: `GET /v2/billing/billing`.

Observed query parameters: `user_uuid`.

[Request schema](schemas/rest-get-v2-billing-billing.request.schema.json) · [Response schema](schemas/rest-get-v2-billing-billing.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-billing-billing.json)


## rest-post-v2-subscription-clientUuid-subscription-purchase

Host: `api.pushpress.com`. Route: `POST /v2/subscription/{clientUuid}/subscription/purchase`.

Observed query parameters: none.

[Request schema](schemas/rest-post-v2-subscription-clientUuid-subscription-purchase.request.schema.json) · [Response schema](schemas/rest-post-v2-subscription-clientUuid-subscription-purchase.response.schema.json) · [All redacted exchanges](examples/rest-post-v2-subscription-clientUuid-subscription-purchase.json)


## rest-get-v2-document-user-documents

Host: `api.pushpress.com`. Route: `GET /v2/document/user-documents`.

Observed query parameters: `active`, `isSigned`, `userUuid`.

[Request schema](schemas/rest-get-v2-document-user-documents.request.schema.json) · [Response schema](schemas/rest-get-v2-document-user-documents.response.schema.json) · [All redacted exchanges](examples/rest-get-v2-document-user-documents.json)


## train-get-organization-configurations-v3

Host: `trainapi.pushpress.com`. Route: `GET /organization/configurations/v3`.

Observed query parameters: none.

[Request schema](schemas/train-get-organization-configurations-v3.request.schema.json) · [Response schema](schemas/train-get-organization-configurations-v3.response.schema.json) · [All redacted exchanges](examples/train-get-organization-configurations-v3.json)


## train-get-workout-classType-date-v1

Host: `trainapi.pushpress.com`. Route: `GET /workout/classType/date/v1`.

Observed query parameters: `clientUid`, `date`, `userUid`.

[Request schema](schemas/train-get-workout-classType-date-v1.request.schema.json) · [Response schema](schemas/train-get-workout-classType-date-v1.response.schema.json) · [All redacted exchanges](examples/train-get-workout-classType-date-v1.json)


## train-get-workout-workoutOfDay-v4

Host: `trainapi.pushpress.com`. Route: `GET /workout/workoutOfDay/v4`.

Observed query parameters: `classTypeUid`, `date`, `includeScore`.

[Request schema](schemas/train-get-workout-workoutOfDay-v4.request.schema.json) · [Response schema](schemas/train-get-workout-workoutOfDay-v4.response.schema.json) · [All redacted exchanges](examples/train-get-workout-workoutOfDay-v4.json)
