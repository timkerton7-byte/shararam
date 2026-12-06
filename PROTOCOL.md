# Протокол Шарарама (FMS/RTMP) — карта вызовов

Извлечено из `server/FMSApi.as` базового клиента (`base_ruffle.swf`).
Сервер отвечает push-вызовами с короткими именами `_XX` (см. `RTMPConnector.as`).

| Код | Метод AS2 | Аргументы |
|-----|-----------|-----------|
| `_AG` | GetUserAvatar | callback |
| `_AGK` | GetBabyAvatar | callback |
| `_AS` | SaveUserAvatarChanges | changes, callback |
| `_ASK` | SaveBabyAvatarChanges | changes, callback |
| `_AW` | DoAutoWash | goodIds, callback |
| `_BCG` | GetUserClubBBCost | userId, callback |
| `_BCS` | SetUserClubBBCost | cost |
| `_BG` | BuyGood | goodId, count, callback, param |
| `_BGB` | BuyBatch | list, callback |
| `_BML` | BuyMicroLicence | priceId, callback |
| `_BMT` | TransmitterBotMessage | botId, missinId, messageText, links |
| `_BPE` | BuyGoodForPE | peGoodId, callback |
| `_CAG` | GetUserClubAccessList | callback |
| `_CAKE` | CakeAction | participate, callback |
| `_CAO` | QueryClubOrder | goodId |
| `_CAQ` | QueryClubAccess | ownerId |
| `_CAR` | ClubAccessResult | userId, ownerId, isAllowed |
| `_CAS` | SaveUserClubAccessListChanges | changes |
| `_CAV` | RegisterClubVisitation | ownerId, callback |
| `_CCG` | GetUserClubCost | userId, callback |
| `_CCS` | SetClubCost | cost |
| `_CIS` | SetUserClubIcon | userClubIconId |
| `_CKC` | SetUserCamp | campId, callback |
| `_CM` | GetClubMap | callback |
| `_COR` | RegisterClubOrder | orderId, callback |
| `_CUR` | CheckUserRights | goodId, count, callback |
| `_D` | UpdateUserData | emitEvent |
| `_DA` | GetUserAccessConditions | callback |
| `_DP` | GetPhoneBalance | callback |
| `_DR` | GetUserProfit | date, callback |
| `_DUTF` | FinishDutyTask | taskId |
| `_DV` | GetUserVisas | userId, callback |
| `_FC` | SaveDepotItemsPrice | changes |
| `_FGB` | FreeGiftBox |  |
| `_FI` | GetFountainInfo | callback |
| `_FL` | GetUserDepot | userId, callback |
| `_FU` | UseFountain | skipTimer, callback |
| `_G` | ApplyRemoteGameEvent | eventName, clientArguments, calledUserId |
| `_G` | ApplyServerGameEvent | eventName, clientArguments |
| `_GBD` | GiftBoxDigCell | i, j, callback |
| `_GBG` | GoodBoxGetAll | callback |
| `_GBT` | GoodBoxTake | itemId, callback |
| `_GC` | SendGameClose | gameId |
| `_GCI` | GetCatalogInfo | catalogId, callback |
| `_GD` | UnregisterGameWaiting |  |
| `_GG` | GetGame | teleportId, callback |
| `_GMB` | GetMoneyBalance | callback |
| `_GMI` | GetMissionInfo | missionId, callback |
| `_GOGI` | GetGroupObjectInfo | objectGroupId, callback |
| `_GOGS` | GetGroupsObjectInfo | objectGroupId, callback |
| `_GOS` | SaveGroupObject | objectGroupId, version, changes, callback |
| `_GOSO` | SetUserLocatonObjectOption | locatonObjectId, name, value |
| `_GOSS` | SaveGroupObjectState | objectGroupId, state |
| `_GPBO` | GetPetBattleOpponents | callback |
| `_GPE` | GatherPositiveEnergy | typeId, callback |
| `_GPI` | GetUserPetInventory | callback |
| `_GR` | RegisterGameWaiting | gameDescriptor, groupId |
| `_GS` | SendGameScore | gameId, scoreInTickets, scoreInPoints, token, callback |
| `_GS0I` | GetPinataInfo | callback |
| `_GS0K` | PinataKick | isPaid, kickState, gameId, token, callback |
| `_GSBS` | GameProcedure | id, callback |
| `_GSD` | GetSomeDataXML | userId, infoTypeId, param1, param2, options, callback |
| `_GUBP` | GetUserBattlePet | userId, callback |
| `_HGAP` | HandGameAwardPack | gameAwardPackId, selectedGameAwardIds, callback |
| `_HW` | DoHandWash | goodId, detergentId, callback |
| `_I` | GetUserInitData | callback |
| `_IB` | InformerBonus | value, callback |
| `_JD` | GetUserGarageData | userId, callback |
| `_JS` | SaveUserGarageChanges | currentUserCarId, changes, callback |
| `_KDF` | KillUserDarkForce | objectTypeId, objectId, callback |
| `_KI` | UsePetInventory | inventoryId, callback |
| `_KS` | GetBabyStatus | callback |
| `_LC` | BroadcastLocationChanges | locationId, changes |
| `_LC` | SaveLocationChanges | locationId, changes |
| `_LCC` | SetCurrentClub | locationId |
| `_LCH` | SetCurrentHome | locationId |
| `_LDC` | GetUserClubLocationData | callback |
| `_LDG` | GetUserLocationData | locationDescriptor, callback |
| `_LDH` | GetUserHomeLocationData | callback |
| `_LDR` | RemoveUserLocationData | locationDescriptor |
| `_LDS` | SetUserLocationData | locationData |
| `_LG` | GetLocation | dstUserId, teleportId, previousLocationId, callback |
| `_LG` | GetUserLocation | userId, callback |
| `_LGI` | GetLocationById | locationId, previousLocationId, callback |
| `_LL` | SetLocationLockStatus | locationId, isLocked, callback |
| `_LM` | UpdateUserMagicAbilities | callback |
| `_LML` | GetUserMagicLevel | userId, callback |
| `_LRD` | GetClubRateDetails | callback |
| `_LRT` | GetTopRatedClubs | callback |
| `_LS` | SetLocation | descriptor, startPoint, startState |
| `_MBA` | AddMissionBot | botId, missionId, state, callback |
| `_MBG` | GetMissionBotState | botId, missionId, callback |
| `_MBR` | RemoveMissionBot | botId, missionId |
| `_MBS` | SetMissionBotState | botId, missionId, state |
| `_MC` | CardMessage | receiverId, cardId |
| `_MCD` | DeleteCardMessage | Id |
| `_MCR` | MarkCardMessageAsRead | Id |
| `_MCS` | SystemCardMessage | cardId |
| `_MMO` | MarkMissionAsOld | missionId |
| `_MP` | PhoneMessage | receiverId, messageText, isFreeMode |
| `_MPD` | DeletePhoneMessage | Id |
| `_MQF` | MiniQuestsBuyQuest | userMiniquestId, callback |
| `_MQP` | MiniQuestsSetPostponed | userMiniquestId, value |
| `_MQTF` | MiniQuestsBuyTask | userMiniquestTaskId, callback |
| `_MSMD` | SmsMarkMessageAsDeleted | targetId |
| `_MSMG` | SmsGetAllMessages | fromId, callback |
| `_MSMR` | MarkPhoneMessageAsRead | Id |
| `_MSS` | SmsAddSticker | targetId, stickerId, callback |
| `_MST` | SmsAddText | targetId, text, callback |
| `_MSTD` | SmsMarkThreadAsDeleted | targetId |
| `_MSTG` | SmsGetThreadMessages | targetId, fromId, callback |
| `_MSTL` | SmsGetThreads | callback |
| `_MSTR` | SmsMarkThreadAsRead | targetId |
| `_MT` | TransmitterMessage | receiverId, messageText |
| `_MTB` | BuyMagicTickets | priceId, offerId, callback |
| `_MTD` | DeleteTransmitterMessage | Id |
| `_MTR` | MarkTransmitterMessageAsRead | Id |
| `_NR` | RemoveUserNotice | id |
| `_NSF` | Ping |  |
| `_NUC` | SendComplaint | userId, complaintTypeId, complaintText, callback |
| `_NUM` | UseMagicAbility | abilityId, targetUserId |
| `_NUS` | Shoot | x, y, weaponType, whizbangType |
| `_NYG` | SendNift | goodId, recipientIds, callback |
| `_OCAC` | OnCatalogClosed | id, callback |
| `_OCC` | OnComixClosed | id, callback |
| `_P` | SetUserAvatarPosition | point, tweenerId, emitEvent |
| `_PA` | GetPetAlms | userId, callback |
| `_PEM` | AttackMonsterWithPE | peGoodId, peObjectId, callback |
| `_PS` | SetUserPetAvatarState | state |
| `_QA` | ActivateQuest | Id, callback |
| `_QF` | FinishQuest | Id, options, callback |
| `_QI` | GetQuestInfo | Id, callback |
| `_QJU` | QueueJoinUser | name, isLisent, isQueue |
| `_QRR` | QueueReleaseResouce | name, userId |
| `_QRU` | QueueRemoveUser | name, userId |
| `_QSIS` | SetIconState | QuestId, State, callback |
| `_QTR` | QueueTakeResouce | name |
| `_QV` | ValidateQuestStep | QuestId, StepId, Result, callback |
| `_RBR` | RegisterBoomboxRelease | ownerId, callback |
| `_RCD` | ReconnectDisable |  |
| `_RD` | UnregisterRoomWaiting |  |
| `_ROBB` | BuyGoodForGActionResObject | actionId, goodId, callback |
| `_ROBR` | BuyGActionResObject | actionId, count, callback |
| `_ROG` | GatherResObject | resObjectId, callback |
| `_ROGI` | GetUserGActionResObjectData | actionId, callback |
| `_ROGR` | GatherGActionResObject | resObjectId, callback |
| `_ROJ` | RoomObjectJoin | type, is_global, callback |
| `_ROO` | RoomObjectOperation | oid, version, opCode, args, is_global, callback |
| `_ROVS` | ValidateGActionState | actionId, state, callback |
| `_RR` | RegisterRoomWaiting | roomDescriptor, groupId |
| `_S` | SetUserAvatarState | state |
| `_SAG` | GetActiveShopAction | topCount, tagIds, callback |
| `_SBD` | SnUserDisown | binding, offGroup |
| `_SCA` | AdminCommand | cmd, data, callback |
| `_SCD` | GetServerTime | callback |
| `_SCT` | Trace | data |
| `_SDB` | SetUserBackground | backgroundId |
| `_SDC` | SetUserCover | coverId |
| `_SDE` | SoundDoEvent | key, parameters |
| `_SDO` | SetOxigenUnits | oxigenUnits |
| `_SDP` | SetDefaultUserPhone | userPhoneId, callback |
| `_SDS` | SetUserSportInventory | sportInventoryId |
| `_SDST` | SetUserSticker | stickerId |
| `_SFN` | SearchSmsFriends | filter, callback |
| `_SGB` | SelectGiftBox | boxId, callback |
| `_SLM` | GetLevelMapData | callback |
| `_SMR` | SaveMissionResult | missionId, value |
| `_SNFP` | GetFriendPanelData | callback |
| `_SNI` | GetSnInvitePanelData | callback |
| `_SOO` | ServerObjectOperation | soName, opName, args |
| `_SPB` | StartPetBattle | opponentId, battlePlaceId, callback |
| `_SPS` | SetUserPetState | userPetId, isActive, callback |
| `_SR` | RecordStatistics | data |
| `_SS` | SetUserAvatarSecrecy | hidden |
| `_SSA` | SetUserSecretAgent | callback |
| `_SSS` | SetStateSound | userId, info |
| `_SUN` | SearchUserByName | filter, callback |
| `_TE` | ExchangeTickets | priceId |
| `_TF` | FinishTutorial | typeId, state, goodId |
| `_UD` | UpdateUserDetails | fullName, gender, birthDate, callback |
| `_UEC` | ChangeUserEmail | email, callback |
| `_UFA` | ApplyUserFriendship | acceptedIdList, deniedIdList |
| `_UFD` | RevokeUserFriendship | friendIdList |
| `_UFG` | GetUserFriends | callback |
| `_UFI` | InviteFriendByEmail | realName, email, callback |
| `_UFO` | GetOnlineUserFriends | callback |
| `_UFQ` | QueryUserFriendship | friendId |
| `_UFQB` | QueryUserFriendshipByName | friendName, callback |
| `_UFR` | GetUserFrientshipRequests | callback |
| `_UFSB` | SetUserFriendBestStatus | friendId, isBest, callback |
| `_UGGB` | GetGrantBlockedUsers | callback |
| `_UGGR` | GetReceivingGrantsAndRequests | callback |
| `_UGR` | ReceiveGrant | userGrantId, sendBack, callback |
| `_UGS` | SendGrant | receiverIds, grantId, callback |
| `_UI` | GetUserInfo | userId, callback |
| `_UIA` | MoveItemsToUserInventoryBin | itemsTypeId, itemsIds, callback |
| `_UIR` | RemoveItemsFromUserInventoryBin | itemsTypeId, itemsIds, callback |
| `_ULI` | GetUserLocationInfo | userId, callback |
| `_ULNS` | SetUserLastNewspaper | lastNewspaperId |
| `_UOG` | GetUserOption | name, callback |
| `_UOS` | SetUserOption | name, value |
| `_URR` | ReceiveRequest | userRequestId, isApproved, callback |
| `_URS` | SendRequest | receiverIds, grantId, callback |
| `_UUB` | BuyUnlock | typeId, objectId, callback |
| `_UUG` | GetUserUnlocks | typeId, callback |
| `_UUS` | UpdateUserSmiles | callback |
| `_VC` | IsVisaAccessPossible | locationId, callback |
| `_VPB` | ValidatePetBattle | battleId, strikes, callback |
| `_WAR` | SendWarninig | userId, callback |
| `_YVP` | YaVideoPrepare | goodId, options, callback |

---

# AWMP — живой протокол Ruffle

`base_ruffle.swf` не использует RTMP: `server.RTMPConnector` подменён на
AWMP поверх WSS. RTMP-порты 3002/3082 отвечают на TCP, но молчат
(middlebox), поэтому единственный рабочий транспорт — AWMP.

## Адреса

Список серверов приходит в ServerAction (`Url`):

| ServerId | AWMP | RTMP (не работает) |
|----------|------|--------------------|
| 11 | `awmps://rtsx.shararam.ru:3007/` | `rtmp://rtsx.shararam.ru:3002` |
| 20 | `awmps://rtsx.shararam.ru:3087/` | `rtmp://rtsx.shararam.ru:3082` |

WebSocket subprotocol: **`awmp.v1`**. `awmps://` → `wss://`.

## ServerAction

`POST https://www.shararam.ru/async/ServerAction`

Заголовки: `Content-Type: text/xml`, `Cookie: SessionId=...; LoginCookieKey=...; _shtm=...`.

Тело:

```xml
<flash user="" hwId="" hash="DJK1YwC2HIURJqwm72Iby8NvfnANE0oV" platform="9" startAction=""/>
```

Ответ — XML:

```xml
<response>
  <system ServerDate="..." RVersion="170" />
  <user UserId="12345678" hwId="..." ticketId="..." RoleFlags="2" />
  <servers>
    <item Id="11" Url="awmps://...:3007/" RTMPUrl="rtmp://...:3002" Load="22" />
    <item Id="20" Url="awmps://...:3087/" RTMPUrl="rtmp://...:3082" Load="69" />
  </servers>
</response>
```

Корень — `<response>` (не `<root>`), серверы — `<item>` внутри `<servers>`.
При протухших cookie появляется атрибут `NotAuthenticated="true"`.

## Кадры

Все кадры — protobuf-подобный TLV: `ключ = field<<3 | wire_type`
(wire type 2 = length-delimited, длина — LEB128), внутри — AMF0.

### HELLO (клиент → сервер)

```
12 <len> 12 <len> AMF0(null, UserId, ServerId, ticket, hwId)
```

`ServerId` — число (double), остальное — строки. Без HELLO сервер закрывает
соединение с кодом **4002**.

### Вызов (клиент → сервер)

```
0d <id u32le> 1a <len> { 0a <len> name | 12 <len> AMF0(args...) }
```

- `0x0d` — field 1, fixed32: id кадра;
- `0x1a` — field 3 (с ответом) или `0x22` — field 4 (без ответа);
- `0x0a` — field 1: имя метода;
- `0x12` — field 2: AMF0-аргументы.

**Критично:** первый id клиента должен совпадать с id из connect-результата,
дальше +1 на кадр. Иначе сервер закрывает с **4000**.

### Connect-результат (сервер → клиент)

```
42 <len> 0d <id u32le> <varint-поля> 32 <len> AMF0({code, description, level})
```

`0x42` — field 8. AMF-объект лежит в field 6 (`0x32`).
`code = NetConnection.Connect.Success`.

### Ответ на вызов (сервер → клиент)

```
52 <len> 0d <id u32le> 12 <len> AMF0(result...)
```

`0x52` — field 10; id — тот же, что у вызова.

### Событие (сервер → клиент)

```
62 <len> 0a <len> name 12 <len> AMF0(values...)
```

`0x62` — field 12, без `0d`-префикса. Примеры: `_DUI` (данные пользователя),
`_UDF` (объекты локации), `_UDF` приходит и как событие, и как ответ `_LG`.

## Вызовы FMSApi

`$_` (с ответом):

```
name = "$"
args = [method, "SRV", null, EcmaArray([]), uid]
uid  = 7 случайных строчных латинских букв
```

`$F` (без callback) — `name = method`, аргументы напрямую.

Основные методы: `_I` GetUserInitData → событие `_DUI`; `_LG` GetLocation →
событие `_UDF` + XML; `_NSF` Ping. Полная карта — таблица выше.

## AMF0

- числа — big-endian double (0x00);
- AS-массив кодируется как ECMA-array: `08` + count + пары + `00 00 09`;
- даты — `0B` + double(ms) + int16(timezone);
- в `_DUI`/`_UDF` встречаются даты и long string (0x0C).

## Коды закрытия

| Код | Причина |
|-----|---------|
| 4000 | неверный id кадра (не взят из connect-результата) |
| 4002 | не отправлен HELLO |
| 1009 | кадр больше inbound-буфера WebSocket (нужно ≥ 16 МБ) |

## Реализации

- Python-эталон: `awmp.py`, `awmp_play.py`, `session.py`.
- Godot: `godot_port/scripts/net/Awmp.gd`, `Net.gd`, `Amf0.gd`.
- Живые кадры: `live_ws_frames.json`, `live_awmp_play.json`.
