# 2026 - 2 사물인터넷과 공학설계 프로젝트


# 개요

시각장애인을 위한 보행 보조기기

## 기능
- 휴대폰에서 목적지를 검색하면 경로를 알려줌
- 경로를 바늘로 알려준다
- 횡단보도 앞에서 진동
- 경로에서 너무 벗어나면 진동

## 구현
### 사용할 부품
- ESP 32

	하드웨어 만들기 전은 가지고 있는 것을 활용할 예정
- 서보 모터

	가지고 있는 180도
	만약 필요하다면 360도
- 진동 모터
	LRA 모터 + 드라이버
	- LRA 모터
		[주문 완료](https://www.devicemart.co.kr/goods/view?no=16113285)
	
	- 드라이버

		[알리 (주문 완료)](https://ko.aliexpress.com/item/1005010795339898.html?src=google&pdp_npi=4%40dis%21KRW%2114935%217470%21%21%21%21%21%40%2112000053531225035%21ppc%21%21%21&src=google&albch=shopping&acnt=624-485-3805&isdl=y&slnk=&plac=&mtctp=&albbt=Google_7_shopping&aff_platform=google&aff_short_key=UneMJZVf&gclsrc=aw.ds&albagn=888888&ds_e_adid=&ds_e_matchtype=&ds_e_device=c&ds_e_network=x&ds_e_product_group_id=&ds_e_product_id=en1005010795339898&ds_e_product_merchant_id=5853142873&ds_e_product_country=ZZ&ds_e_product_language=en&ds_e_product_channel=online&ds_e_product_store_id=&ds_url_v=2&albcp=23236047526&albag=&isSmbAutoCall=false&needSmbHouyi=false&gad_source=1&gad_campaignid=23231856944&gbraid=0AAAAA_Dz3HEawuSehH0Ye3HddwiQ0tEtv&gclid=CjwKCAjwuobXBhBXEiwAYUaIlWu8YvB-rQKxgHEDODaZP1Ixys6PtPxU2LPfpqDyvOBjun_zx6rQoRoCNqkQAvD_BwE)

- IMU 센서

	- BNO055

		[알리 (주문 완료)](https://ko.aliexpress.com/item/1005005499172228.html?src=google&src=google&albch=shopping&acnt=624-485-3805&isdl=y&slnk=&plac=&mtctp=&albbt=Google_7_shopping&aff_platform=google&aff_short_key=UneMJZVf&gclsrc=aw.ds&albagn=888888&ds_e_adid=&ds_e_matchtype=&ds_e_device=c&ds_e_network=x&ds_e_product_group_id=&ds_e_product_id=ko1005005499172228&ds_e_product_merchant_id=5853142873&ds_e_product_country=KR&ds_e_product_language=ko&ds_e_product_channel=online&ds_e_product_store_id=&ds_url_v=2&albcp=23747090526&albag=&isSmbAutoCall=false&needSmbHouyi=false&gad_source=1&gad_campaignid=23757049402&gbraid=0AAAAA_Dz3HFwbOODKhueuQdqIknE8u58W&gclid=CjwKCAjwuobXBhBXEiwAYUaIlcpInvtES248kG8N-IgafSJny9tl4CL8mVk-YHA51w2aGS83DBRYbxoCNHQQAvD_BwE)

- GPS 센서

	휴대폰의 위치 데이터를 이용하는 방식으로 대체

### 사용할 API / 프레임워크
- google map api
- Flutter (for Android application)
- PlatformIO

## Flow
### ESP 32


### Android application