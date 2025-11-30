1. 用戶檔案模組 (Profile)
Module: chat_platform::profile

此模組負責管理用戶的鏈上身份、個人資料及社交連結。

create_profile

註冊新帳號，創建 Profile 物件並將其記錄到全局註冊表中。

config: Object ID - AppConfig 的物件 ID。

registry: Object ID - ProfileRegistry 的共享物件 ID (Shared Object)。

custom_id: String - 用戶自訂的唯一 ID (Unique ID)。

display_name: String - 顯示名稱 (Display Name)。

avatar_blob_id: String - Walrus 存儲上的圖片 Blob ID。

public_key: vector<u8> - 用戶的公鑰。

clock: 0x6 - 系統時鐘物件 (Sui Clock)。

update_profile

更新用戶的基本資料（暱稱、頭像、公鑰）。

config: Object ID - AppConfig 的物件 ID。

profile: Object ID - 用戶持有的 Profile 物件 ID。

display_name: String - 新的暱稱。

avatar_blob_id: String - 新的頭像 Blob ID。

public_key: vector<u8> - 新的公鑰。

set_bio

設定或更新個人簡介 (Bio)。

config: Object ID - AppConfig 的物件 ID。

profile: Object ID - 用戶持有的 Profile 物件 ID。

bioStr: String - 簡介內容文字。

set_social

新增或更新社交媒體連結。

config: Object ID - AppConfig 的物件 ID。

profile: Object ID - 用戶持有的 Profile 物件 ID。

app_name: String - 平台名稱 (作為 Key，例如 "Twitter", "Github")。

url: String - 連結網址。

remove_social

移除指定的社交媒體連結。

config: Object ID - AppConfig 的物件 ID。

profile: Object ID - 用戶持有的 Profile 物件 ID。

app_name: String - 要移除的平台名稱 Key。

2. 聊天室模組 (Chat)
Module: chat_platform::chat

此模組負責聊天室的創建、訊息發送及權限管理（加密/封鎖）。

create_chat

建立一個新的聊天室（支援公開或加密模式）。

config: Object ID - AppConfig 的物件 ID。

user_index: Object ID - 用戶持有的 UserChatIndex 物件 ID。

name: String - 聊天室名稱。

is_encrypted: bool - 是否為加密聊天室。

encrypted_key: vector<u8> - 加密金鑰 (若是公開房，請傳入空陣列 [])。

clock: 0x6 - 系統時鐘物件。

join_chat

加入一個公開的聊天室（注意： 此函數不可用於加密房）。

config: Object ID - AppConfig 的物件 ID。

chat: Object ID - 目標 ChatRoom 的物件 ID。

user_index: Object ID - 用戶持有的 UserChatIndex 物件 ID。

invite_to_chat

邀請特定用戶進入加密聊天室。

config: Object ID - AppConfig 的物件 ID。

chat: Object ID - 目標 ChatRoom 的物件 ID。

invitee_index: Object ID - 受邀者 (對方) 的 UserChatIndex 物件 ID。

encrypted_key_for_invitee: vector<u8> - 使用受邀者公鑰加密後的房間金鑰。

leave_chat

主動離開聊天室。

config: Object ID - AppConfig 的物件 ID。

chat: Object ID - 目標 ChatRoom 的物件 ID。

user_index: Object ID - 用戶持有的 UserChatIndex 物件 ID。

send_message

在聊天室中發送訊息。

config: Object ID - AppConfig 的物件 ID。

chat: Object ID - 目標 ChatRoom 的物件 ID。

content_type: u8 - 內容類型枚舉：

0: Text (純文字)

1: Image (圖片)

2: File (檔案)

content: String - 訊息內容文字或是檔案的 Blob ID。

clock: 0x6 - 系統時鐘物件。

block_user

封鎖指定用戶（阻止對方邀請你進入加密聊天室）。

config: Object ID - AppConfig 的物件 ID。

user_index: Object ID - 用戶持有的 UserChatIndex 物件 ID。

target: address - 要封鎖的目標錢包地址。

unblock_user

解除對指定用戶的封鎖。

config: Object ID - AppConfig 的物件 ID。

user_index: Object ID - 用戶持有的 UserChatIndex 物件 ID。

target: address - 要解鎖的目標錢包地址。